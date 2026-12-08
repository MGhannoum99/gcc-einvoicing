namespace CloudIT.EInvoicing.UAE;

/// <summary>How a customer takes part in UAE e-invoicing. It decides the buyer electronic address (IBT-049).</summary>
enum 70100202 "CIT UAE Buyer Status"
{
    Extensible = false;

    value(0; Participant)
    {
        Caption = 'UAE e-invoicing participant';
    }
    value(1; "Not Onboarded")
    {
        Caption = 'Not on UAE e-invoicing (0235:9900000098)';
    }
    value(2; "Export No Peppol ID")
    {
        Caption = 'Export, buyer has no Peppol ID (0235:9900000099)';
    }
    value(3; Consumer)
    {
        Caption = 'Consumer, out of scope';
    }
}
