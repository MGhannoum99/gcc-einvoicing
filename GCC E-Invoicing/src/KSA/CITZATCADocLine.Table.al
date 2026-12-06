namespace CloudIT.EInvoicing.KSA;

table 70100003 "CIT ZATCA Doc. Line"
{
    Caption = 'ZATCA Document Line Buffer';
    TableType = Temporary;
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { Caption = 'Line No.'; }
        field(2; Description; Text[250]) { Caption = 'Description'; }
        field(3; Quantity; Decimal) { Caption = 'Quantity'; DecimalPlaces = 0 : 5; }
        field(4; "Unit Code"; Code[10]) { Caption = 'UN/ECE unit code'; InitValue = 'PCE'; }
        field(5; "Unit Price"; Decimal) { Caption = 'Unit Price (net)'; DecimalPlaces = 2 : 5; }
        field(6; "Line Allowance"; Decimal) { Caption = 'Line Allowance'; AutoFormatType = 1; }
        field(7; "Line Amount"; Decimal) { Caption = 'Line extension amount (excl. VAT)'; AutoFormatType = 1; }
        field(8; "VAT Category"; Code[2]) { Caption = 'VAT Category (S, Z, E, O)'; }
        field(9; "VAT %"; Decimal) { Caption = 'VAT %'; DecimalPlaces = 0 : 2; }
        field(10; "VAT Amount"; Decimal) { Caption = 'VAT Amount'; AutoFormatType = 1; }
        field(11; "Exemption Code"; Code[20]) { Caption = 'Exemption reason code (VATEX-SA-...)'; }
        field(12; "Exemption Reason"; Text[250]) { Caption = 'Exemption reason'; }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}
