namespace CloudIT.EInvoicing.KSA;

using Microsoft.Sales.History;

// Same field IDs as on Sales Header, so posting copies them.
tableextension 70827580 "CIT ZATCA Sales Inv. Header" extends "Sales Invoice Header"
{
    fields
    {
        field(70827575; "CIT ZATCA Note Reason"; Text[250]) { Caption = 'Credit or debit note reason'; DataClassification = CustomerContent; }
        field(70827576; "CIT ZATCA Debit Note"; Boolean) { Caption = 'ZATCA debit note'; DataClassification = CustomerContent; }
        field(70827577; "CIT ZATCA Orig. Invoice No."; Code[20]) { Caption = 'Original invoice no.'; DataClassification = CustomerContent; }
        field(70827578; "CIT ZATCA Status"; Text[50])
        {
            Caption = 'ZATCA status';
            FieldClass = FlowField;
            CalcFormula = lookup("CIT ZATCA Submission"."ZATCA Status" where("Document No." = field("No.")));
            Editable = false;
        }
    }
}
