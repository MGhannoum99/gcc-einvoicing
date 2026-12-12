namespace CloudIT.EInvoicing.UAE;

page 70100201 "CIT UAE Submissions"
{
    Caption = 'UAE E-Invoice Submissions';
    PageType = List;
    SourceTable = "CIT UAE Submission";
    ApplicationArea = All;
    UsageCategory = Lists;
    Editable = false;
    SourceTableView = sorting("E-Document Entry No.") order(descending);

    layout
    {
        area(Content)
        {
            repeater(Submissions)
            {
                field("E-Document Entry No."; Rec."E-Document Entry No.") { ToolTip = 'Specifies the e-document.'; }
                field("Document No."; Rec."Document No.") { ToolTip = 'Specifies the sales document number.'; }
                field(Incoming; Rec.Incoming) { ToolTip = 'Specifies whether the document was received from a supplier.'; }
                field(ASP; Rec.ASP) { ToolTip = 'Specifies the Accredited Service Provider.'; }
                field("ASP Document ID"; Rec."ASP Document ID") { ToolTip = 'Specifies the document ID at the ASP.'; }
                field(Status; Rec.Status) { ToolTip = 'Specifies the latest status from the ASP.'; }
                field("Status Message"; Rec."Status Message") { ToolTip = 'Specifies the latest message from the ASP, including rejection reasons.'; }
                field("Submitted At"; Rec."Submitted At") { ToolTip = 'Specifies when the document was sent or received.'; }
                field("Last Status At"; Rec."Last Status At") { ToolTip = 'Specifies when the status was last read.'; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ShowResponse)
            {
                Caption = 'Show last response';
                ToolTip = 'Shows the last response from the ASP.';
                Image = ViewDetails;

                trigger OnAction()
                begin
                    Message(Rec.GetLastResponse());
                end;
            }
        }
    }
}
