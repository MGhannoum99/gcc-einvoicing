namespace CloudIT.EInvoicing.KSA;

using Microsoft.Sales.History;

pageextension 70827581 "CIS ZATCA Posted Sales Invoice" extends "Posted Sales Invoice"
{
    layout
    {
        addafter("External Document No.")
        {
            field("CIS ZATCA Status"; Rec."CIS ZATCA Status") { ApplicationArea = All; ToolTip = 'Specifies ZATCA''s answer for this document: CLEARED, REPORTED, NOT_CLEARED or NOT_REPORTED. Blank means it has not been sent.'; }
            field("CIS ZATCA Debit Note"; Rec."CIS ZATCA Debit Note") { ApplicationArea = All; Editable = false; ToolTip = 'Specifies that this invoice was sent to ZATCA as a debit note.'; }
            field("CIS ZATCA Orig. Invoice No."; Rec."CIS ZATCA Orig. Invoice No.") { ApplicationArea = All; Editable = false; ToolTip = 'Specifies the invoice this debit note adds to.'; }
            field("CIS ZATCA Note Reason"; Rec."CIS ZATCA Note Reason") { ApplicationArea = All; Editable = false; Caption = 'ZATCA note reason'; ToolTip = 'Specifies the reason sent to ZATCA for this debit note.'; }
        }
    }
}
