namespace CloudIT.EInvoicing.KSA;

using Microsoft.Sales.History;

// Same field ID as on Sales Header, so posting copies it.
tableextension 70100004 "CIT ZATCA Sales Cr.Memo Hdr." extends "Sales Cr.Memo Header"
{
    fields
    {
        field(70100000; "CIT ZATCA Note Reason"; Text[250]) { Caption = 'Credit or debit note reason'; DataClassification = CustomerContent; }
        field(70100003; "CIT ZATCA Status"; Text[50])
        {
            Caption = 'ZATCA status';
            FieldClass = FlowField;
            CalcFormula = lookup("CIT ZATCA Submission"."ZATCA Status" where("Document No." = field("No.")));
            Editable = false;
        }
    }
}
