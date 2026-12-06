namespace CloudIT.EInvoicing.KSA;

/// <summary>
/// Country-neutral invoice data that the UBL builder serializes. Mapping from Business
/// Central documents fills this buffer; the builder never reads base-app tables, which keeps
/// the XML logic testable with plain test data.
/// </summary>
table 70100002 "CIT ZATCA Doc. Header"
{
    Caption = 'ZATCA Document Header Buffer';
    TableType = Temporary;
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Document No."; Code[20]) { Caption = 'Document No.'; }
        field(2; "Document UUID"; Guid) { Caption = 'Document UUID'; }
        field(3; "Issue Date"; Date) { Caption = 'Issue Date'; }
        field(4; "Issue Time"; Time) { Caption = 'Issue Time'; }
        field(5; "Type Code"; Code[3]) { Caption = 'Type Code (388 invoice, 381 credit note, 383 debit note)'; }
        field(6; Simplified; Boolean) { Caption = 'Simplified (B2C)'; }
        field(7; "Currency Code"; Code[3]) { Caption = 'Currency Code'; }
        field(8; "Currency Factor"; Decimal) { Caption = 'Currency Factor (document currency per SAR)'; DecimalPlaces = 0 : 15; }
        field(9; ICV; BigInteger) { Caption = 'Invoice Counter Value'; }
        field(10; PIH; Text[100]) { Caption = 'Previous Invoice Hash'; }
        field(11; "Supply Date"; Date) { Caption = 'Supply Date'; }
        field(12; "Billing Reference No."; Code[20]) { Caption = 'Billing Reference (original invoice)'; }
        field(13; "Instruction Note"; Text[250]) { Caption = 'Reason for credit or debit note'; }
        field(14; "Payment Means Code"; Code[10]) { Caption = 'Payment Means Code'; InitValue = '10'; }

        field(20; "Seller Name"; Text[250]) { Caption = 'Seller Name'; }
        field(21; "Seller VAT No."; Text[20]) { Caption = 'Seller VAT No.'; }
        field(22; "Seller ID Scheme"; Code[10]) { Caption = 'Seller ID Scheme'; InitValue = 'CRN'; }
        field(23; "Seller ID"; Text[50]) { Caption = 'Seller ID'; }
        field(24; "Seller Street"; Text[100]) { Caption = 'Seller Street'; }
        field(25; "Seller Building No."; Text[10]) { Caption = 'Seller Building No.'; }
        field(26; "Seller Additional No."; Text[10]) { Caption = 'Seller Additional No.'; }
        field(27; "Seller District"; Text[100]) { Caption = 'Seller District'; }
        field(28; "Seller City"; Text[100]) { Caption = 'Seller City'; }
        field(29; "Seller Postal Code"; Text[10]) { Caption = 'Seller Postal Code'; }
        field(30; "Seller Country"; Code[2]) { Caption = 'Seller Country'; InitValue = 'SA'; }

        field(40; "Buyer Name"; Text[250]) { Caption = 'Buyer Name'; }
        field(41; "Buyer VAT No."; Text[20]) { Caption = 'Buyer VAT No.'; }
        field(42; "Buyer ID Scheme"; Code[10]) { Caption = 'Buyer ID Scheme'; }
        field(43; "Buyer ID"; Text[50]) { Caption = 'Buyer ID'; }
        field(44; "Buyer Street"; Text[100]) { Caption = 'Buyer Street'; }
        field(45; "Buyer Building No."; Text[10]) { Caption = 'Buyer Building No.'; }
        field(46; "Buyer Additional No."; Text[10]) { Caption = 'Buyer Additional No.'; }
        field(47; "Buyer District"; Text[100]) { Caption = 'Buyer District'; }
        field(48; "Buyer City"; Text[100]) { Caption = 'Buyer City'; }
        field(49; "Buyer Postal Code"; Text[10]) { Caption = 'Buyer Postal Code'; }
        field(50; "Buyer Country"; Code[2]) { Caption = 'Buyer Country'; }

        field(60; "Document Allowance"; Decimal) { Caption = 'Document-level allowance (excl. VAT)'; AutoFormatType = 1; }
        field(61; "Allowance VAT Category"; Code[2]) { Caption = 'Allowance VAT Category'; }
        field(62; "Allowance VAT %"; Decimal) { Caption = 'Allowance VAT %'; }
        field(63; "Prepaid Amount"; Decimal) { Caption = 'Prepaid Amount'; AutoFormatType = 1; }
    }

    keys
    {
        key(PK; "Document No.") { Clustered = true; }
    }
}
