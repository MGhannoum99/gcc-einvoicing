namespace CloudIT.EInvoicing.KSA;

using Microsoft.Sales.Document;

// Same field ID on the document and the posted credit memo, so posting copies it.
tableextension 70100003 "CIT ZATCA Sales Header" extends "Sales Header"
{
    fields
    {
        field(70100000; "CIT ZATCA Note Reason"; Text[250])
        {
            Caption = 'Credit or debit note reason';
            ToolTip = 'Specifies why the credit or debit note is issued. ZATCA requires it on every credit and debit note.';
            DataClassification = CustomerContent;
        }
    }
}
