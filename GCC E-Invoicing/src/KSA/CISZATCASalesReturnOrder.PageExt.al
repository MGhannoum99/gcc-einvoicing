namespace CloudIT.EInvoicing.KSA;

using Microsoft.Sales.Document;

pageextension 70827578 "CIS ZATCA Sales Return Order" extends "Sales Return Order"
{
    layout
    {
        addafter("External Document No.")
        {
            field("CIS ZATCA Note Reason"; Rec."CIS ZATCA Note Reason")
            {
                ApplicationArea = All;
                Caption = 'ZATCA note reason';
                ToolTip = 'Specifies why the credit note is issued, for example Goods returned or Price correction. ZATCA requires it on every credit note.';
            }
        }
    }
}
