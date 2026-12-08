namespace CloudIT.EInvoicing.UAE;

using Microsoft.Sales.History;

tableextension 70100205 "CIT UAE Sales Cr.Memo Hdr." extends "Sales Cr.Memo Header"
{
    // Same field numbers on Sales Header and the posted headers, so posting copies them with TransferFields.
    fields
    {
        field(70100200; "CIT UAE Transaction Type"; Code[8])
        {
            Caption = 'UAE transaction type';
            ToolTip = 'Specifies the eight PINT AE transaction type flags: free trade zone, deemed supply, margin scheme, summary invoice, continuous supply, disclosed agent billing, e-commerce, exports. For example 00000001 for an export.';
            DataClassification = CustomerContent;
        }
        field(70100201; "CIT UAE Credit Reason"; Code[20])
        {
            Caption = 'UAE credit note reason';
            ToolTip = 'Specifies the credit note reason code: DL8.61.1.A to DL8.61.1.E, or VD for a volume discount.';
            DataClassification = CustomerContent;
        }
        field(70100202; "CIT UAE Orig. Invoice No."; Code[20])
        {
            Caption = 'UAE original invoice no.';
            ToolTip = 'Specifies the invoice that a credit note corrects, when Applies-to Doc. No. is empty.';
            DataClassification = CustomerContent;
        }
    }
}
