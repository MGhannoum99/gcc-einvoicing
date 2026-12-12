namespace CloudIT.EInvoicing.KSA;

using Microsoft.Sales.History;

pageextension 70100006 "CIT ZATCA Posted Sales Invoice" extends "Posted Sales Invoice"
{
    layout
    {
        addafter("External Document No.")
        {
            field("CIT ZATCA Status"; Rec."CIT ZATCA Status") { ApplicationArea = All; ToolTip = 'Specifies ZATCA''s answer for this document: CLEARED, REPORTED, NOT_CLEARED or NOT_REPORTED. Blank means it has not been sent.'; }
            field("CIT ZATCA Debit Note"; Rec."CIT ZATCA Debit Note") { ApplicationArea = All; Editable = false; ToolTip = 'Specifies that this invoice was sent to ZATCA as a debit note.'; }
            field("CIT ZATCA Orig. Invoice No."; Rec."CIT ZATCA Orig. Invoice No.") { ApplicationArea = All; Editable = false; ToolTip = 'Specifies the invoice this debit note adds to.'; }
            field("CIT ZATCA Note Reason"; Rec."CIT ZATCA Note Reason") { ApplicationArea = All; Editable = false; Caption = 'ZATCA note reason'; ToolTip = 'Specifies the reason sent to ZATCA for this debit note.'; }
        }
    }
}
