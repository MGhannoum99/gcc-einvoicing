namespace CloudIT.EInvoicing.UAE;

/// <summary>Item type (BTAE-13). G needs an HS code, S a service accounting code, B both.</summary>
enum 70100205 "CIT UAE Item Type"
{
    Extensible = false;

    value(0; " ") { Caption = ' '; }
    value(1; G) { Caption = 'Goods'; }
    value(2; S) { Caption = 'Services'; }
    value(3; B) { Caption = 'Both'; }
}
