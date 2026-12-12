namespace CloudIT.EInvoicing.KSA;

using Microsoft.Sales.History;

// Same field IDs as on Sales Header, so posting copies them.
tableextension 70100005 "CIT ZATCA Sales Inv. Header" extends "Sales Invoice Header"
{
    fields
    {
        field(70100000; "CIT ZATCA Note Reason"; Text[250]) { Caption = 'Credit or debit note reason'; DataClassification = CustomerContent; }
        field(70100001; "CIT ZATCA Debit Note"; Boolean) { Caption = 'ZATCA debit note'; DataClassification = CustomerContent; }
        field(70100002; "CIT ZATCA Orig. Invoice No."; Code[20]) { Caption = 'Original invoice no.'; DataClassification = CustomerContent; }
        field(70100003; "CIT ZATCA Status"; Text[50])
        {
            Caption = 'ZATCA status';
            FieldClass = FlowField;
            CalcFormula = lookup("CIT ZATCA Submission"."ZATCA Status" where("Document No." = field("No.")));
            Editable = false;
        }
    }
}
