namespace CloudIT.EInvoicing.KSA;

using Microsoft.Sales.History;

pageextension 70827579 "CIS ZATCA Posted Sales Cr.Memo" extends "Posted Sales Credit Memo"
{
    layout
    {
        addafter("External Document No.")
        {
            field("CIS ZATCA Status"; Rec."CIS ZATCA Status") { ApplicationArea = All; ToolTip = 'Specifies ZATCA''s answer for this document: CLEARED, REPORTED, NOT_CLEARED or NOT_REPORTED. Blank means it has not been sent.'; }
            field("CIS ZATCA Note Reason"; Rec."CIS ZATCA Note Reason")
            {
                ApplicationArea = All;
                Caption = 'ZATCA note reason';
                ToolTip = 'Specifies the reason sent to ZATCA for this credit note.';
                Editable = false;
            }
        }
    }
}
