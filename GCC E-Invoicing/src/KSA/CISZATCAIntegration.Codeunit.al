namespace CloudIT.EInvoicing.KSA;

using Microsoft.eServices.EDocument;
using Microsoft.eServices.EDocument.Integration.Interfaces;
using Microsoft.eServices.EDocument.Integration.Receive;
using Microsoft.eServices.EDocument.Integration.Send;
using System.Text;
using System.Utilities;

/// <summary>
/// E-Document service integration "ZATCA Fatoora": clears standard invoices and reports
/// simplified invoices. Both APIs answer synchronously, so no response handler is needed.
/// </summary>
codeunit 70827592 "CIS ZATCA Integration" implements IDocumentSender, IDocumentReceiver
{
    Access = Internal;

    var
        EgsExpiredErr: Label 'The production CSID of EGS unit %1 expired on %2, so ZATCA will not accept this document. Onboard a new EGS unit, make it the default and create the e-document again.', Comment = '%1 = EGS unit code, %2 = expiry date and time';
        NoSubmissionErr: Label 'No ZATCA data was found for this e-document. Re-create the e-document.';
        RejectedErr: Label 'ZATCA rejected the document (HTTP %1): %2', Comment = '%1 = status code, %2 = ZATCA validation messages';

    procedure Send(var EDocument: Record "E-Document"; var EDocumentService: Record "E-Document Service"; SendContext: Codeunit SendContext)
    var
        Setup: Record "CIS ZATCA Setup";
        EGSUnit: Record "CIS ZATCA EGS Unit";
        Submission: Record "CIS ZATCA Submission";
        EDocumentErrorHelper: Codeunit "E-Document Error Helper";
        ApiClient: Codeunit "CIS ZATCA API Client";
        Onboarding: Codeunit "CIS ZATCA Onboarding";
        Base64Convert: Codeunit "Base64 Convert";
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Response: JsonObject;
        HttpRequest: HttpRequestMessage;
        HttpResponse: HttpResponseMessage;
        InvoiceXmlBase64: Text;
        Uuid: Text;
    begin
        if not Submission.Get(EDocument."Entry No") then
            Error(NoSubmissionErr);
        Setup.GetRecordOnce();
        EGSUnit.Get(Submission."EGS Unit Code");
        EGSUnit.CheckEnvironment();
        if EGSUnit.IsCertificateExpired() then
            Error(EgsExpiredErr, EGSUnit.Code, EGSUnit."Certificate Expires On");
        TempBlob := SendContext.GetTempBlob();
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        InvoiceXmlBase64 := Base64Convert.ToBase64(InStr);
        Uuid := LowerCase(DelChr(Format(Submission."Document UUID"), '=', '{}'));

        // The API's user name is the binarySecurityToken (Base64 of the Base64 certificate), not the stored certificate.
        if Submission.Simplified then
            Response := ApiClient.ReportInvoice(Setup, Onboarding.EncodeToken(EGSUnit.GetCertificate(true)), EGSUnit.GetCsidSecret(true), Submission."Invoice Hash", Uuid, InvoiceXmlBase64)
        else
            Response := ApiClient.ClearInvoice(Setup, Onboarding.EncodeToken(EGSUnit.GetCertificate(true)), EGSUnit.GetCsidSecret(true), Submission."Invoice Hash", Uuid, InvoiceXmlBase64);

        // Hand the exchange to the framework so it appears under Integration Logs.
        ApiClient.GetLastHttpMessages(HttpRequest, HttpResponse);
        SendContext.Http().SetHttpRequestMessage(HttpRequest);
        SendContext.Http().SetHttpResponseMessage(HttpResponse);
        SaveResponse(Submission, ApiClient, Response);
        // 200 = accepted, 202 = accepted with warnings; anything else is a rejection or an outage.
        if not (ApiClient.GetLastStatusCode() in [200, 202]) then
            EDocumentErrorHelper.LogSimpleErrorMessage(EDocument, StrSubstNo(RejectedErr, ApiClient.GetLastStatusCode(), ApiClient.GetLastResponseText()));
    end;

    procedure ReceiveDocuments(var EDocumentService: Record "E-Document Service"; DocumentsMetadata: Codeunit "Temp Blob List"; ReceiveContext: Codeunit ReceiveContext)
    begin
        // ZATCA does not deliver inbound invoices.
    end;

    procedure DownloadDocument(var EDocument: Record "E-Document"; var EDocumentService: Record "E-Document Service"; DocumentMetadata: Codeunit "Temp Blob"; ReceiveContext: Codeunit ReceiveContext)
    begin
    end;

    local procedure SaveResponse(var Submission: Record "CIS ZATCA Submission"; ApiClient: Codeunit "CIS ZATCA API Client"; Response: JsonObject)
    var
        Base64Convert: Codeunit "Base64 Convert";
        Token: JsonToken;
        OutStr: OutStream;
    begin
        Submission."HTTP Status" := ApiClient.GetLastStatusCode();
        Submission."Submitted At" := CurrentDateTime();
        if Response.Get('clearanceStatus', Token) then
            Submission."ZATCA Status" := CopyStr(Token.AsValue().AsText(), 1, MaxStrLen(Submission."ZATCA Status"));
        if Response.Get('reportingStatus', Token) then
            Submission."ZATCA Status" := CopyStr(Token.AsValue().AsText(), 1, MaxStrLen(Submission."ZATCA Status"));
        Submission."Last Response".CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText(ApiClient.GetLastResponseText());
        if Response.Get('clearedInvoice', Token) then
            if not Token.AsValue().IsNull() then begin
                // The cleared XML, stamped by ZATCA, is the legal invoice to share and print.
                Submission."Cleared XML".CreateOutStream(OutStr, TextEncoding::UTF8);
                OutStr.WriteText(Base64Convert.FromBase64(Token.AsValue().AsText()));
            end;
        Submission.Modify();
    end;
}
