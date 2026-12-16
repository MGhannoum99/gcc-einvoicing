namespace CloudIT.EInvoicing.KSA;

using Microsoft.Sales.Document;

pageextension 70827577 "CIS ZATCA Sales Credit Memo" extends "Sales Credit Memo"
{
    layout
    {
        addafter("External Document No.")
        {
            field(CISZATCAReasonCode; Rec."Reason Code") { ApplicationArea = All; ToolTip = 'Specifies the reason code for the credit memo. Its description fills the ZATCA note reason.'; }
            field("CIS ZATCA Note Reason"; Rec."CIS ZATCA Note Reason")
            {
                ApplicationArea = All;
                Caption = 'ZATCA note reason';
                ToolTip = 'Specifies why the credit note is issued, for example Goods returned or Price correction. ZATCA requires it on every credit note.';
            }
        }
    }
}
