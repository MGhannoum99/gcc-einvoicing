namespace CloudIT.EInvoicing.KSA;

using Microsoft.Sales.Document;

pageextension 70100003 "CIT ZATCA Sales Return Order" extends "Sales Return Order"
{
    layout
    {
        addafter("External Document No.")
        {
            field("CIT ZATCA Note Reason"; Rec."CIT ZATCA Note Reason")
            {
                ApplicationArea = All;
                Caption = 'ZATCA note reason';
                ToolTip = 'Specifies why the credit note is issued, for example Goods returned or Price correction. ZATCA requires it on every credit note.';
            }
        }
    }
}
