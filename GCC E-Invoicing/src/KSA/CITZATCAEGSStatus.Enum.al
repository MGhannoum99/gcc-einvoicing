namespace CloudIT.EInvoicing.KSA;

enum 70100001 "CIT ZATCA EGS Status"
{
    Extensible = false;

    value(0; New) { Caption = 'New'; }
    value(1; "Key Created") { Caption = 'Key created'; }
    value(2; "Compliance CSID") { Caption = 'Compliance CSID received'; }
    value(3; "Compliance Checked") { Caption = 'Compliance checks passed'; }
    value(4; Active) { Caption = 'Active (production CSID)'; }
    value(5; Expired) { Caption = 'Expired'; }
}
