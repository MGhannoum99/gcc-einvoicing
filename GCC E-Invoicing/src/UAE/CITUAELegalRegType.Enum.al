namespace CloudIT.EInvoicing.UAE;

/// <summary>Legal registration identifier type (BTAE-15, BTAE-16). The XML value is the schemeAgencyID.</summary>
enum 70100201 "CIT UAE Legal Reg. Type"
{
    Extensible = false;

    value(0; " ") { Caption = ' '; }
    value(1; TL) { Caption = 'Commercial/trade license (TL)'; }
    value(2; EID) { Caption = 'Emirates ID (EID)'; }
    value(3; PAS) { Caption = 'Passport (PAS)'; }
    value(4; CD) { Caption = 'Cabinet decision (CD)'; }
}
