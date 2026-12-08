namespace CloudIT.EInvoicing.UAE;

using Microsoft.eServices.EDocument;
using Microsoft.eServices.EDocument.Integration.Interfaces;
using Microsoft.eServices.EDocument.Integration.Receive;
using Microsoft.eServices.EDocument.Integration.Send;
using System.Utilities;

/// <summary>
/// E-Document service integration "UAE ASP": sends PINT AE documents through the ASP chosen in
/// UAE E-Invoicing Setup, polls their status, and receives supplier e-invoices. All ASP-specific
/// work is in the adapter behind "CIT UAE ASP Adapter".
/// </summary>
codeunit 70100204 "CIT UAE Integration" implements IDocumentSender, IDocumentResponseHandler, IDocumentReceiver
{
    Access = Internal;

    var
        NoSubmissionErr: Label 'No UAE e-invoice data was found for this e-document. Re-create the e-document.';
        NoAspErr: Label 'Choose an Accredited Service Provider in UAE E-Invoicing Setup.';
        RejectedErr: Label 'The ASP rejected the document: %1', Comment = '%1 = ASP message';
        NoDocumentIdErr: Label 'The incoming document has no ASP document ID.';

    procedure Send(var EDocument: Record "E-Document"; var EDocumentService: Record "E-Document Service"; SendContext: Codeunit SendContext)
    var
        Setup: Record "CIT UAE Setup";
        Submission: Record "CIT UAE Submission";
        EDocumentErrorHelper: Codeunit "E-Document Error Helper";
        Adapter: Interface "CIT UAE ASP Adapter";
        HttpRequest: HttpRequestMessage;
        HttpResponse: HttpResponseMessage;
    begin
        GetSetup(Setup);
        if not Submission.Get(EDocument."Entry No") then
            Error(NoSubmissionErr);
        Adapter := Setup.ASP;
        Submission.ASP := Setup.ASP;
        Submission."ASP Document ID" := CopyStr(Adapter.SendDocument(Setup, Submission, SendContext.GetTempBlob(), HttpRequest, HttpResponse), 1, MaxStrLen(Submission."ASP Document ID"));
        Submission."Submitted At" := CurrentDateTime();
        Submission.Modify();
        LogHttp(SendContext, HttpRequest, HttpResponse);
        if Submission.Status in [Submission.Status::Rejected, Submission.Status::Error] then
            EDocumentErrorHelper.LogSimpleErrorMessage(EDocument, StrSubstNo(RejectedErr, Submission."Status Message"));
    end;

    procedure GetResponse(var EDocument: Record "E-Document"; var EDocumentService: Record "E-Document Service"; SendContext: Codeunit SendContext): Boolean
    var
        Setup: Record "CIT UAE Setup";
        Submission: Record "CIT UAE Submission";
        EDocumentErrorHelper: Codeunit "E-Document Error Helper";
        Adapter: Interface "CIT UAE ASP Adapter";
        HttpRequest: HttpRequestMessage;
        HttpResponse: HttpResponseMessage;
        IsFinal: Boolean;
    begin
        GetSetup(Setup);
        if not Submission.Get(EDocument."Entry No") then
            Error(NoSubmissionErr);
        Adapter := Submission.ASP;
        IsFinal := Adapter.GetStatus(Setup, Submission, HttpRequest, HttpResponse);
        Submission.Modify();
        LogHttp(SendContext, HttpRequest, HttpResponse);
        if Submission.Status in [Submission.Status::Rejected, Submission.Status::Error] then begin
            EDocumentErrorHelper.LogSimpleErrorMessage(EDocument, StrSubstNo(RejectedErr, Submission."Status Message"));
            exit(true);
        end;
        exit(IsFinal);
    end;

    procedure ReceiveDocuments(var EDocumentService: Record "E-Document Service"; DocumentsMetadata: Codeunit "Temp Blob List"; ReceiveContext: Codeunit ReceiveContext)
    var
        Setup: Record "CIT UAE Setup";
        TempBlob: Codeunit "Temp Blob";
        Adapter: Interface "CIT UAE ASP Adapter";
        HttpRequest: HttpRequestMessage;
        HttpResponse: HttpResponseMessage;
        DocumentIds: List of [Text];
        DocumentId: Text;
        OutStr: OutStream;
    begin
        GetSetup(Setup);
        if not Setup."Receive Incoming Documents" then
            exit;
        Adapter := Setup.ASP;
        Adapter.ListIncomingDocuments(Setup, DocumentIds, HttpRequest, HttpResponse);
        if HttpResponse.HttpStatusCode() <> 0 then begin
            ReceiveContext.Http().SetHttpRequestMessage(HttpRequest);
            ReceiveContext.Http().SetHttpResponseMessage(HttpResponse);
        end;
        foreach DocumentId in DocumentIds do begin
            Clear(TempBlob);
            TempBlob.CreateOutStream(OutStr, TextEncoding::UTF8);
            OutStr.WriteText(DocumentId);
            DocumentsMetadata.Add(TempBlob);
        end;
    end;

    procedure DownloadDocument(var EDocument: Record "E-Document"; var EDocumentService: Record "E-Document Service"; DocumentMetadata: Codeunit "Temp Blob"; ReceiveContext: Codeunit ReceiveContext)
    var
        Setup: Record "CIT UAE Setup";
        Submission: Record "CIT UAE Submission";
        EDocumentErrorHelper: Codeunit "E-Document Error Helper";
        DocumentXml: Codeunit "Temp Blob";
        Adapter: Interface "CIT UAE ASP Adapter";
        HttpRequest: HttpRequestMessage;
        HttpResponse: HttpResponseMessage;
        InStr: InStream;
        OutStr: OutStream;
        DocumentId: Text;
    begin
        GetSetup(Setup);
        DocumentMetadata.CreateInStream(InStr, TextEncoding::UTF8);
        InStr.ReadText(DocumentId);
        if DocumentId = '' then begin
            EDocumentErrorHelper.LogSimpleErrorMessage(EDocument, NoDocumentIdErr);
            exit;
        end;

        Adapter := Setup.ASP;
        Adapter.DownloadIncomingDocument(Setup, DocumentId, DocumentXml, HttpRequest, HttpResponse);
        if HttpResponse.HttpStatusCode() <> 0 then begin
            ReceiveContext.Http().SetHttpRequestMessage(HttpRequest);
            ReceiveContext.Http().SetHttpResponseMessage(HttpResponse);
        end;
        DocumentXml.CreateInStream(InStr, TextEncoding::UTF8);
        ReceiveContext.GetTempBlob().CreateOutStream(OutStr, TextEncoding::UTF8);
        CopyStream(OutStr, InStr);

        Submission.Init();
        Submission."E-Document Entry No." := EDocument."Entry No";
        Submission.Incoming := true;
        Submission.ASP := Setup.ASP;
        Submission."ASP Document ID" := CopyStr(DocumentId, 1, MaxStrLen(Submission."ASP Document ID"));
        Submission.Status := Submission.Status::Delivered;
        Submission."Submitted At" := CurrentDateTime();
        if not Submission.Insert() then
            Submission.Modify();

        Adapter.MarkIncomingDocumentReceived(Setup, DocumentId);
    end;

    local procedure GetSetup(var Setup: Record "CIT UAE Setup")
    begin
        Setup.GetRecordOnce();
        if Setup.ASP = Setup.ASP::" " then
            Error(NoAspErr);
    end;

    local procedure LogHttp(SendContext: Codeunit SendContext; HttpRequest: HttpRequestMessage; HttpResponse: HttpResponseMessage)
    begin
        // The loopback adapter makes no HTTP call; there is nothing to log then.
        if HttpResponse.HttpStatusCode() = 0 then
            exit;
        SendContext.Http().SetHttpRequestMessage(HttpRequest);
        SendContext.Http().SetHttpResponseMessage(HttpResponse);
    end;
}
