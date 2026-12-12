namespace CloudIT.EInvoicing.KSA;

using Microsoft.Sales.Document;

pageextension 70100002 "CIT ZATCA Sales Credit Memo" extends "Sales Credit Memo"
{
    layout
    {
        addafter("External Document No.")
        {
            field(CITZATCAReasonCode; Rec."Reason Code") { ApplicationArea = All; ToolTip = 'Specifies the reason code for the credit memo. Its description fills the ZATCA note reason.'; }
            field("CIT ZATCA Note Reason"; Rec."CIT ZATCA Note Reason")
            {
                ApplicationArea = All;
                Caption = 'ZATCA note reason';
                ToolTip = 'Specifies why the credit note is issued, for example Goods returned or Price correction. ZATCA requires it on every credit note.';
            }
        }
    }
}
