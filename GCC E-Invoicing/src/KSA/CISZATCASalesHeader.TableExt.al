namespace CloudIT.EInvoicing.KSA;

using Microsoft.Sales.Document;
using Microsoft.Sales.History;

// Same field IDs on the document and the posted invoice and credit memo, so posting copies them.
tableextension 70827578 "CIS ZATCA Sales Header" extends "Sales Header"
{
    fields
    {
        field(70827575; "CIS ZATCA Note Reason"; Text[250])
        {
            Caption = 'Credit or debit note reason';
            ToolTip = 'Specifies why the credit or debit note is issued. ZATCA requires it on every credit and debit note.';
            DataClassification = CustomerContent;
        }
        field(70827576; "CIS ZATCA Debit Note"; Boolean)
        {
            Caption = 'ZATCA debit note';
            ToolTip = 'Specifies that this sales invoice is a debit note that adds to an invoice already sent to ZATCA, for example for a price increase.';
            DataClassification = CustomerContent;
        }
        field(70827577; "CIS ZATCA Orig. Invoice No."; Code[20])
        {
            Caption = 'Original invoice no.';
            ToolTip = 'Specifies the posted sales invoice that this debit note adds to. ZATCA requires it on every debit note.';
            DataClassification = CustomerContent;
            TableRelation = "Sales Invoice Header"."No." where("Bill-to Customer No." = field("Bill-to Customer No."));
        }
    }
}
