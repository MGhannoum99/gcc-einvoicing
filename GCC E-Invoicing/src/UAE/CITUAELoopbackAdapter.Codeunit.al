namespace CloudIT.EInvoicing.UAE;

using System.Utilities;

/// <summary>
/// Test adapter with no ASP behind it. It checks that the document is well-formed XML and
/// marks it accepted, then delivered and reported, so the whole E-Document flow can be tried
/// in a sandbox before an ASP contract exists. Never use it in production.
/// </summary>
codeunit 70100205 "CIT UAE Loopback Adapter" implements "CIT UAE ASP Adapter"
{
    Access = Internal;

    var
        NotXmlErr: Label 'The document is not well-formed XML.';
        AcceptedTxt: Label 'Accepted by the loopback test adapter. Nothing was sent.';
        ReportedTxt: Label 'Loopback test adapter: marked delivered and reported. Nothing was sent.';
        NoIncomingErr: Label 'The loopback test adapter has no incoming documents.';

    procedure SendDocument(Setup: Record "CIT UAE Setup"; var Submission: Record "CIT UAE Submission"; DocumentXml: Codeunit "Temp Blob"; var HttpRequest: HttpRequestMessage; var HttpResponse: HttpResponseMessage): Text
    var
        Document: XmlDocument;
        InStr: InStream;
    begin
        DocumentXml.CreateInStream(InStr, TextEncoding::UTF8);
        if not XmlDocument.ReadFrom(InStr, Document) then begin
            Submission.Status := Submission.Status::Error;
            Submission."Status Message" := NotXmlErr;
            exit('');
        end;
        Submission.Status := Submission.Status::"Accepted by ASP";
        Submission."Status Message" := AcceptedTxt;
        Submission.SetLastResponse(AcceptedTxt);
        exit('LOOPBACK-' + LowerCase(DelChr(Format(CreateGuid()), '=', '{}')));
    end;

    procedure GetStatus(Setup: Record "CIT UAE Setup"; var Submission: Record "CIT UAE Submission"; var HttpRequest: HttpRequestMessage; var HttpResponse: HttpResponseMessage): Boolean
    begin
        if Submission.Status = Submission.Status::"Accepted by ASP" then begin
            Submission.Status := Submission.Status::"Reported to FTA";
            Submission."Status Message" := ReportedTxt;
            Submission.SetLastResponse(ReportedTxt);
        end;
        exit(Submission.Status in [Submission.Status::"Reported to FTA", Submission.Status::Rejected, Submission.Status::Error]);
    end;

    procedure ListIncomingDocuments(Setup: Record "CIT UAE Setup"; var DocumentIds: List of [Text]; var HttpRequest: HttpRequestMessage; var HttpResponse: HttpResponseMessage)
    begin
    end;

    procedure DownloadIncomingDocument(Setup: Record "CIT UAE Setup"; DocumentId: Text; var DocumentXml: Codeunit "Temp Blob"; var HttpRequest: HttpRequestMessage; var HttpResponse: HttpResponseMessage)
    begin
        Error(NoIncomingErr);
    end;

    procedure MarkIncomingDocumentReceived(Setup: Record "CIT UAE Setup"; DocumentId: Text)
    begin
    end;
}
