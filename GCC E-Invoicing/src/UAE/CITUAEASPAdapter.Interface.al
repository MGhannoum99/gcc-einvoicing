namespace CloudIT.EInvoicing.UAE;

using System.Utilities;

/// <summary>
/// One Accredited Service Provider (ASP) API. The UAE service integration calls only this
/// interface, so a new ASP is a new enum value plus one codeunit; mapping, validation and
/// the E-Document flow stay unchanged.
/// </summary>
interface "CIT UAE ASP Adapter"
{
    /// <summary>Sends one PINT AE document. Returns the ASP's document ID and fills the submission with status and response.</summary>
    procedure SendDocument(Setup: Record "CIT UAE Setup"; var Submission: Record "CIT UAE Submission"; DocumentXml: Codeunit "Temp Blob"; var HttpRequest: HttpRequestMessage; var HttpResponse: HttpResponseMessage): Text;

    /// <summary>Reads the current status from the ASP. Returns true when the status is final (delivered, reported or rejected).</summary>
    procedure GetStatus(Setup: Record "CIT UAE Setup"; var Submission: Record "CIT UAE Submission"; var HttpRequest: HttpRequestMessage; var HttpResponse: HttpResponseMessage): Boolean;

    /// <summary>Lists incoming documents that are ready to download. Adds one ASP document ID per entry.</summary>
    procedure ListIncomingDocuments(Setup: Record "CIT UAE Setup"; var DocumentIds: List of [Text]; var HttpRequest: HttpRequestMessage; var HttpResponse: HttpResponseMessage);

    /// <summary>Downloads one incoming PINT AE document as UBL XML.</summary>
    procedure DownloadIncomingDocument(Setup: Record "CIT UAE Setup"; DocumentId: Text; var DocumentXml: Codeunit "Temp Blob"; var HttpRequest: HttpRequestMessage; var HttpResponse: HttpResponseMessage);

    /// <summary>Tells the ASP that an incoming document was received, so it is not listed again.</summary>
    procedure MarkIncomingDocumentReceived(Setup: Record "CIT UAE Setup"; DocumentId: Text);
}
