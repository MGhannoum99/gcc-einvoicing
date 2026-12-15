namespace CloudIT.EInvoicing.UAE;

using Microsoft.Sales.History;

tableextension 70827780 "CIT UAE Sales Cr.Memo Hdr." extends "Sales Cr.Memo Header"
{
    // Same field numbers on Sales Header and the posted headers, so posting copies them with TransferFields.
    fields
    {
        field(70827775; "CIT UAE Transaction Type"; Code[8])
        {
            Caption = 'UAE transaction type';
            ToolTip = 'Specifies the eight PINT AE transaction type flags: free trade zone, deemed supply, margin scheme, summary invoice, continuous supply, disclosed agent billing, e-commerce, exports. For example 00000001 for an export.';
            DataClassification = CustomerContent;
        }
        field(70827776; "CIT UAE Credit Reason"; Code[20])
        {
            Caption = 'UAE credit note reason';
            ToolTip = 'Specifies the credit note reason code: DL8.61.1.A to DL8.61.1.E, or VD for a volume discount.';
            DataClassification = CustomerContent;
        }
        field(70827777; "CIT UAE Orig. Invoice No."; Code[20])
        {
            Caption = 'UAE original invoice no.';
            ToolTip = 'Specifies the invoice that a credit note corrects, when Applies-to Doc. No. is empty.';
            DataClassification = CustomerContent;
        }
        field(70827778; "CIT UAE Period Start"; Date)
        {
            Caption = 'UAE invoice period start';
            ToolTip = 'Specifies the first day of the billing period. Required for a summary invoice (transaction flag 4) and used for continuous supplies (flag 5).';
            DataClassification = CustomerContent;
        }
        field(70827779; "CIT UAE Period End"; Date)
        {
            Caption = 'UAE invoice period end';
            ToolTip = 'Specifies the last day of the billing period for a summary invoice or continuous supply.';
            DataClassification = CustomerContent;
        }
        field(70827780; "CIT UAE Principal TRN"; Text[20])
        {
            Caption = 'UAE principal TRN';
            ToolTip = 'Specifies the TRN of the principal you invoice on behalf of, for disclosed agent billing (transaction flag 6). It must differ from your own TRN.';
            DataClassification = CustomerContent;
        }
        field(70827781; "CIT UAE Beneficiary ID"; Text[50])
        {
            Caption = 'UAE free zone beneficiary ID';
            ToolTip = 'Specifies the beneficiary ID for a supply involving a free trade zone (transaction flag 1).';
            DataClassification = CustomerContent;
        }
    }
}
