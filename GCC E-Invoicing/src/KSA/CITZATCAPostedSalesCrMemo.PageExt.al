namespace CloudIT.EInvoicing.KSA;

using Microsoft.Sales.History;

pageextension 70100004 "CIT ZATCA Posted Sales Cr.Memo" extends "Posted Sales Credit Memo"
{
    layout
    {
        addafter("External Document No.")
        {
            field("CIT ZATCA Note Reason"; Rec."CIT ZATCA Note Reason")
            {
                ApplicationArea = All;
                Caption = 'ZATCA note reason';
                ToolTip = 'Specifies the reason sent to ZATCA for this credit note.';
                Editable = false;
            }
        }
    }
}
