namespace CloudIT.EInvoicing.UAE;

/// <summary>Accredited Service Providers that the connector can talk to. Each value names its adapter codeunit.</summary>
enum 70827775 "CIS UAE ASP" implements "CIS UAE ASP Adapter"
{
    Extensible = true;
    DefaultImplementation = "CIS UAE ASP Adapter" = "CIS UAE Loopback Adapter";

    value(0; " ")
    {
        Caption = ' ';
    }
    value(1; "Loopback (testing)")
    {
        Caption = 'Loopback test adapter (no ASP)';
        Implementation = "CIS UAE ASP Adapter" = "CIS UAE Loopback Adapter";
    }
    value(2; Pagero)
    {
        Caption = 'Pagero';
        Implementation = "CIS UAE ASP Adapter" = "CIS UAE Pagero Adapter";
    }
}
