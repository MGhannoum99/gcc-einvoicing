namespace CloudIT.EInvoicing.KSA;

using Microsoft.Foundation.Company;

tableextension 70100000 "CIT ZATCA Company Info." extends "Company Information"
{
    fields
    {
        field(70100000; "CIT ZATCA CR No."; Text[20]) { Caption = 'Commercial registration no.'; DataClassification = CustomerContent; }
        field(70100001; "CIT ZATCA Building No."; Text[10]) { Caption = 'Building no.'; DataClassification = CustomerContent; }
        field(70100002; "CIT ZATCA Additional No."; Text[10]) { Caption = 'Additional no.'; DataClassification = CustomerContent; }
        field(70100003; "CIT ZATCA District"; Text[100]) { Caption = 'District'; DataClassification = CustomerContent; }
    }
}
