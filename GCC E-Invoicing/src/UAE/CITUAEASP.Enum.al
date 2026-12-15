namespace CloudIT.EInvoicing.UAE;

/// <summary>Accredited Service Providers that the connector can talk to. Each value names its adapter codeunit.</summary>
enum 70827775 "CIT UAE ASP" implements "CIT UAE ASP Adapter"
{
    Extensible = true;
    DefaultImplementation = "CIT UAE ASP Adapter" = "CIT UAE Loopback Adapter";

    value(0; " ")
    {
        Caption = ' ';
    }
    value(1; "Loopback (testing)")
    {
        Caption = 'Loopback test adapter (no ASP)';
        Implementation = "CIT UAE ASP Adapter" = "CIT UAE Loopback Adapter";
    }
    value(2; Pagero)
    {
        Caption = 'Pagero';
        Implementation = "CIT UAE ASP Adapter" = "CIT UAE Pagero Adapter";
    }
}
