namespace CloudIT.EInvoicing.UAE;

/// <summary>One finding of the pre-send validation, with the PINT AE field or rule it comes from.</summary>
table 70100204 "CIT UAE Validation Issue"
{
    Caption = 'UAE E-Invoice Validation Issue';
    TableType = Temporary;
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { Caption = 'Entry No.'; }
        field(2; "Field Reference"; Code[30]) { Caption = 'PINT AE field or rule'; }
        field(3; Message; Text[500]) { Caption = 'Message'; }
        field(4; "Line No."; Integer) { Caption = 'Line No.'; BlankZero = true; }
        field(5; "Fix In"; Text[100]) { Caption = 'Where to fix it'; }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}
