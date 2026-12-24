namespace CloudIT.EInvoicing.KSA;

using System.Utilities;

/// <summary>What was sent to ZATCA for each e-document and what ZATCA answered.</summary>
page 70827578 "CIS ZATCA Submissions"
{
    Caption = 'ZATCA Submissions';
    PageType = List;
    SourceTable = "CIS ZATCA Submission";
    SourceTableView = sorting("E-Document Entry No.") order(descending);
    UsageCategory = Lists;
    ApplicationArea = All;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("E-Document Entry No."; Rec."E-Document Entry No.") { ToolTip = 'Specifies the e-document this submission belongs to.'; }
                field("Document No."; Rec."Document No.") { ToolTip = 'Specifies the posted document number.'; }
                field(Simplified; Rec.Simplified) { ToolTip = 'Specifies whether the document is simplified (reported) rather than standard (cleared).'; }
                field("ZATCA Status"; Rec."ZATCA Status") { ToolTip = 'Specifies ZATCA''s answer, such as CLEARED, REPORTED or NOT_CLEARED.'; }
                field("HTTP Status"; Rec."HTTP Status") { ToolTip = 'Specifies the HTTP status ZATCA returned: 200 accepted, 202 accepted with warnings, 400 rejected.'; }
                field("Submitted At"; Rec."Submitted At") { ToolTip = 'Specifies when the document was last sent to ZATCA.'; }
                field("EGS Unit Code"; Rec."EGS Unit Code") { ToolTip = 'Specifies the EGS unit that signed the document.'; }
                field(ICV; Rec.ICV) { ToolTip = 'Specifies the invoice counter value of the document.'; }
                field("Invoice Hash"; Rec."Invoice Hash") { ToolTip = 'Specifies the invoice hash; the next document carries it as its previous invoice hash.'; }
                field("Earlier Signature"; Rec."Earlier Signature") { ToolTip = 'Specifies the EGS unit and counter that signed this document before it was released to be signed again by another unit.'; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ShowResponse)
            {
                Caption = 'Show ZATCA response';
                ToolTip = 'Show the full answer ZATCA returned, including validation warnings and errors.';
                Image = ViewDetails;

                trigger OnAction()
                begin
                    Message('%1', Rec.GetBlobText(Rec.FieldNo("Last Response")));
                end;
            }
            action(DownloadSigned)
            {
                Caption = 'Download signed XML';
                ToolTip = 'Download the signed invoice XML that was sent to ZATCA.';
                Image = ExportFile;

                trigger OnAction()
                begin
                    DownloadBlob(Rec.FieldNo("Signed XML"), 'signed');
                end;
            }
            action(SignAgain)
            {
                Caption = 'Sign again with default EGS unit';
                ToolTip = 'For a document ZATCA refused (HTTP 400) or whose EGS unit could not sign in (HTTP 401 or 403), let the current default EGS unit sign it again. Afterwards, run Recreate Document and Send Document on the e-document. Documents ZATCA accepted, or whose outcome is unknown, cannot be signed again.';
                Image = Signature;

                trigger OnAction()
                begin
                    Rec.ReleaseForDefaultUnit();
                    CurrPage.Update(false);
                end;
            }
            action(DownloadEarlierSigned)
            {
                Caption = 'Download earlier signed XML';
                ToolTip = 'Download the signed XML from before the document was signed again by another EGS unit, kept for audit.';
                Image = ExportFile;

                trigger OnAction()
                begin
                    DownloadBlob(Rec.FieldNo("Earlier Signed XML"), 'earlier-signed');
                end;
            }
            action(DownloadCleared)
            {
                Caption = 'Download cleared XML';
                ToolTip = 'Download the XML stamped by ZATCA at clearance. For standard invoices this is the legal invoice.';
                Image = Export;

                trigger OnAction()
                begin
                    DownloadBlob(Rec.FieldNo("Cleared XML"), 'cleared');
                end;
            }
        }
        area(Promoted)
        {
            actionref(ShowResponse_Promoted; ShowResponse) { }
            actionref(DownloadCleared_Promoted; DownloadCleared) { }
        }
    }

    var
        NothingToDownloadErr: Label 'There is nothing to download for this submission.';
        FileNameTxt: Label '%1-%2.xml', Locked = true;

    local procedure DownloadBlob(FieldNo: Integer; Suffix: Text)
    var
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
        InStr: InStream;
        Content: Text;
        FileName: Text;
    begin
        Content := Rec.GetBlobText(FieldNo);
        if Content = '' then
            Error(NothingToDownloadErr);
        TempBlob.CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText(Content);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        FileName := StrSubstNo(FileNameTxt, Rec."Document No.", Suffix);
        DownloadFromStream(InStr, '', '', '', FileName);
    end;

}
