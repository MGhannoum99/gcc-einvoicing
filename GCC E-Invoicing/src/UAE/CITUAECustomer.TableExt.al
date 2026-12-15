namespace CloudIT.EInvoicing.UAE;

using Microsoft.Sales.Customer;

tableextension 70827775 "CIT UAE Customer" extends Customer
{
    fields
    {
        field(70827775; "CIT UAE Buyer Status"; Enum "CIT UAE Buyer Status")
        {
            Caption = 'UAE e-invoicing status';
            ToolTip = 'Specifies how the customer takes part in UAE e-invoicing. It decides the buyer electronic address on the e-invoice.';
            DataClassification = CustomerContent;
        }
        field(70827776; "CIT UAE TIN"; Code[10])
        {
            Caption = 'UAE TIN';
            ToolTip = 'Specifies the customer''s 10-digit Tax Identification Number, used as its electronic address (0235 scheme).';
            DataClassification = CustomerContent;
        }
        field(70827777; "CIT UAE Legal Reg. Type"; Enum "CIT UAE Legal Reg. Type")
        {
            Caption = 'UAE legal registration type';
            DataClassification = CustomerContent;
        }
        field(70827778; "CIT UAE Legal Reg. ID"; Text[50])
        {
            Caption = 'UAE legal registration ID';
            ToolTip = 'Specifies the customer''s trade license, Emirates ID, passport or cabinet decision number.';
            DataClassification = CustomerContent;
        }
        field(70827779; "CIT UAE Legal Reg. Authority"; Text[100])
        {
            Caption = 'Issuing authority or passport country';
            DataClassification = CustomerContent;
        }
        field(70827780; "CIT UAE Emirate"; Code[3])
        {
            Caption = 'Emirate';
            ToolTip = 'Specifies the emirate of the billing address: AUH, DXB, SHJ, UAQ, FUJ, AJM or RAK. For customers outside the UAE, the County field is used.';
            DataClassification = CustomerContent;
        }
        field(70827781; "CIT UAE Transaction Type"; Code[8])
        {
            Caption = 'Default UAE transaction type';
            ToolTip = 'Specifies the eight transaction type flags copied to new sales documents, for example 00000001 for exports.';
            DataClassification = CustomerContent;
            InitValue = '00000000';
        }
    }
}
