namespace CloudIT.EInvoicing.KSA;

using Microsoft.eServices.EDocument;

enumextension 70827575 "CIT ZATCA Format" extends "E-Document Format"
{
    value(70827575; "CIT ZATCA UBL 2.1")
    {
        Caption = 'ZATCA UBL 2.1 (Saudi Arabia)';
        Implementation = "E-Document" = "CIT ZATCA Format";
    }
}
