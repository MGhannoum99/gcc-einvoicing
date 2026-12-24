namespace CloudIT.EInvoicing.UAE;

/// <summary>
/// PINT AE document data that the builder serializes and the validator checks. Mapping from
/// Business Central documents fills this buffer; neither the builder nor the validator reads
/// base-app tables.
/// </summary>
table 70827776 "CIS UAE Doc. Header"
{
    Caption = 'UAE Document Header Buffer';
    TableType = Temporary;
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Document No."; Code[20]) { Caption = 'Document No.'; }
        field(2; "Document UUID"; Guid) { Caption = 'Document UUID (BTAE-07)'; }
        field(3; "Issue Date"; Date) { Caption = 'Issue Date'; }
        field(4; "Due Date"; Date) { Caption = 'Due Date'; }
        field(5; "Type Code"; Code[3]) { Caption = 'Type Code (380 tax invoice, 381 tax credit note, 480 commercial invoice, 81 commercial credit note)'; }
        field(6; "Transaction Type"; Code[8]) { Caption = 'Transaction type flags (BTAE-02)'; }
        field(7; "Currency Code"; Code[3]) { Caption = 'Currency Code'; }
        field(8; "AED Rate"; Decimal) { Caption = 'AED per unit of document currency (BTAE-04)'; DecimalPlaces = 0 : 6; }
        field(9; "LCY Code"; Code[10]) { Caption = 'Local currency code'; }
        field(10; "Buyer Reference"; Text[35]) { Caption = 'Buyer Reference'; }
        field(11; "Credit Reason"; Code[20]) { Caption = 'Credit note reason (BTAE-03)'; }
        field(12; "Billing Reference No."; Code[20]) { Caption = 'Preceding invoice'; }
        field(13; "Billing Reference Date"; Date) { Caption = 'Preceding invoice date'; }
        field(14; "Payment Means Code"; Code[10]) { Caption = 'Payment Means Code'; }
        field(15; "Payee IBAN"; Text[50]) { Caption = 'Payee IBAN'; }
        field(16; "Source Is Draft"; Boolean) { Caption = 'Built from an unposted document'; }
        field(17; "Period Start"; Date) { Caption = 'Invoice period start (IBT-073)'; }
        field(18; "Period End"; Date) { Caption = 'Invoice period end (IBT-074)'; }
        field(19; "Principal ID"; Text[20]) { Caption = 'Principal TRN for disclosed agent billing (BTAE-14)'; }

        field(20; "Seller Name"; Text[250]) { Caption = 'Seller Name'; }
        field(21; "Seller TIN"; Code[10]) { Caption = 'Seller TIN'; }
        field(22; "Seller TRN"; Text[20]) { Caption = 'Seller TRN'; }
        field(23; "Seller Legal Reg. Type"; Enum "CIS UAE Legal Reg. Type") { Caption = 'Seller legal registration type'; }
        field(24; "Seller Legal Reg. ID"; Text[50]) { Caption = 'Seller legal registration ID'; }
        field(25; "Seller Legal Reg. Authority"; Text[100]) { Caption = 'Seller issuing authority'; }
        field(26; "Seller Street"; Text[100]) { Caption = 'Seller Street'; }
        field(27; "Seller City"; Text[30]) { Caption = 'Seller City'; }
        field(28; "Seller Subdivision"; Code[30]) { Caption = 'Seller Emirate'; }
        field(29; "Seller Country"; Code[2]) { Caption = 'Seller Country'; InitValue = 'AE'; }

        field(40; "Buyer No."; Code[20]) { Caption = 'Customer No.'; }
        field(41; "Buyer Name"; Text[100]) { Caption = 'Buyer Name'; }
        field(42; "Buyer Status"; Enum "CIS UAE Buyer Status") { Caption = 'Buyer Status'; }
        field(43; "Buyer Endpoint"; Code[10]) { Caption = 'Buyer electronic address'; }
        field(44; "Buyer TRN"; Text[20]) { Caption = 'Buyer TRN'; }
        field(45; "Buyer Legal Reg. Type"; Enum "CIS UAE Legal Reg. Type") { Caption = 'Buyer legal registration type'; }
        field(46; "Buyer Legal Reg. ID"; Text[50]) { Caption = 'Buyer legal registration ID'; }
        field(47; "Buyer Legal Reg. Authority"; Text[100]) { Caption = 'Buyer issuing authority'; }
        field(48; "Buyer Street"; Text[100]) { Caption = 'Buyer Street'; }
        field(49; "Buyer City"; Text[30]) { Caption = 'Buyer City'; }
        field(50; "Buyer Post Code"; Code[20]) { Caption = 'Buyer Post Code'; }
        field(51; "Buyer Subdivision"; Code[30]) { Caption = 'Buyer Emirate or State'; }
        field(52; "Buyer Country"; Code[2]) { Caption = 'Buyer Country'; }
        field(53; "Beneficiary ID"; Text[50]) { Caption = 'Free trade zone beneficiary ID (BTAE-01)'; }

        field(60; "Delivery Street"; Text[100]) { Caption = 'Deliver-to Street'; }
        field(61; "Delivery City"; Text[30]) { Caption = 'Deliver-to City'; }
        field(62; "Delivery Subdivision"; Code[30]) { Caption = 'Deliver-to Emirate or State'; }
        field(63; "Delivery Country"; Code[2]) { Caption = 'Deliver-to Country'; }
    }

    keys
    {
        key(PK; "Document No.") { Clustered = true; }
    }

    procedure IsCreditNote(): Boolean
    begin
        exit("Type Code" in ['381', '81']);
    end;

    /// <summary>Commercial invoice (480) or credit note (81): only exempt or out-of-scope supplies.</summary>
    procedure IsCommercial(): Boolean
    begin
        exit("Type Code" in ['480', '81']);
    end;

    procedure IsForeignCurrency(): Boolean
    begin
        exit("Currency Code" <> 'AED');
    end;

    procedure IsExport(): Boolean
    begin
        exit(HasFlag(8));
    end;

    /// <summary>True when transaction type flag 1 to 8 (BTAE-02) is set.</summary>
    procedure HasFlag(Position: Integer): Boolean
    begin
        exit(CopyStr("Transaction Type", Position, 1) = '1');
    end;
}
