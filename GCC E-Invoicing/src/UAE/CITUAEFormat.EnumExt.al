namespace CloudIT.EInvoicing.UAE;

using Microsoft.eServices.EDocument;

enumextension 70100200 "CIT UAE Format" extends "E-Document Format"
{
    value(70100200; "CIT UAE PINT AE")
    {
        Caption = 'PINT AE (United Arab Emirates)';
        Implementation = "E-Document" = "CIT UAE Format";
    }
}
