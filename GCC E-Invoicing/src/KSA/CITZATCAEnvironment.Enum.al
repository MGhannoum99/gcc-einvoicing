namespace CloudIT.EInvoicing.KSA;

enum 70827575 "CIT ZATCA Environment"
{
    Extensible = false;

    value(0; Sandbox)
    {
        Caption = 'Developer portal sandbox';
    }
    value(1; Simulation)
    {
        Caption = 'Simulation';
    }
    value(2; Production)
    {
        Caption = 'Production';
    }
}
