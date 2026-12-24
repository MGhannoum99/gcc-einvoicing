namespace CloudIT.EInvoicing.UAE;

table 70827777 "CIS UAE Doc. Line"
{
    Caption = 'UAE Document Line Buffer';
    TableType = Temporary;
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { Caption = 'Line No.'; }
        field(2; Name; Text[100]) { Caption = 'Item name'; }
        field(3; Description; Text[250]) { Caption = 'Item description'; }
        field(4; Quantity; Decimal) { Caption = 'Quantity'; DecimalPlaces = 0 : 5; }
        field(5; "Unit Code"; Code[10]) { Caption = 'UN/ECE unit code'; }
        field(6; "Unit Price"; Decimal) { Caption = 'Unit price excl. VAT (gross price)'; DecimalPlaces = 0 : 5; }
        field(7; "Line Amount"; Decimal) { Caption = 'Line net amount excl. VAT'; AutoFormatType = 1; }
        field(8; "VAT Amount"; Decimal) { Caption = 'Line VAT amount'; AutoFormatType = 1; }
        field(9; "Tax Category"; Code[2]) { Caption = 'Tax category (S, Z, E, O, AE, N)'; }
        field(10; "VAT %"; Decimal) { Caption = 'VAT %'; DecimalPlaces = 0 : 2; }
        field(11; "Exemption Code"; Code[20]) { Caption = 'Exemption reason code'; }
        field(12; "Exemption Reason"; Text[250]) { Caption = 'Exemption reason'; }
        field(13; "Item Type"; Enum "CIS UAE Item Type") { Caption = 'Item type (BTAE-13)'; }
        field(14; "HS Code"; Code[20]) { Caption = 'HS code'; }
        field(15; "Service Accounting Code"; Code[20]) { Caption = 'Service accounting code'; }
        field(16; "VAT Setup Key"; Text[50]) { Caption = 'VAT posting setup (business / product)'; }
        field(17; "Unsupported VAT Type"; Boolean) { Caption = 'Sales tax or another unsupported VAT calculation'; }
        field(18; "RCM Goods Type"; Code[20]) { Caption = 'Reverse charge goods type (BTAE-09)'; }
        field(19; GTIN; Code[14]) { Caption = 'Item standard identifier, GTIN (IBT-157)'; }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}
