namespace CloudIT.EInvoicing.KSA;

using Microsoft.Sales.History;

// Same field ID as on Sales Header, so posting copies it.
tableextension 70827579 "CIS ZATCA Sales Cr.Memo Hdr." extends "Sales Cr.Memo Header"
{
    fields
    {
        field(70827575; "CIS ZATCA Note Reason"; Text[250]) { Caption = 'Credit or debit note reason'; DataClassification = CustomerContent; }
        field(70827578; "CIS ZATCA Status"; Text[50])
        {
            Caption = 'ZATCA status';
            FieldClass = FlowField;
            CalcFormula = lookup("CIS ZATCA Submission"."ZATCA Status" where("Document No." = field("No.")));
            Editable = false;
        }
    }
}
