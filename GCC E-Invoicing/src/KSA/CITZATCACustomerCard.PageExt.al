namespace CloudIT.EInvoicing.KSA;

using Microsoft.Sales.Customer;

pageextension 70100001 "CIT ZATCA Customer Card" extends "Customer Card"
{
    layout
    {
        addlast(Invoicing)
        {
            group(CITZATCA)
            {
                Caption = 'ZATCA e-invoicing (Saudi Arabia)';
                field("CIT ZATCA Simplified"; Rec."CIT ZATCA Simplified")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies whether invoices to this customer are simplified (B2C, reported) instead of standard (B2B, cleared).';
                }
                field("CIT ZATCA Building No."; Rec."CIT ZATCA Building No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the 4-digit building number of the customer''s national address.';
                }
                field("CIT ZATCA Additional No."; Rec."CIT ZATCA Additional No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the additional number of the customer''s national address.';
                }
                field("CIT ZATCA District"; Rec."CIT ZATCA District")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the district of the customer''s national address.';
                }
                field("CIT ZATCA Buyer ID Scheme"; Rec."CIT ZATCA Buyer ID Scheme")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the scheme of the buyer ID, for example CRN, NAT or TIN.';
                }
                field("CIT ZATCA Buyer ID"; Rec."CIT ZATCA Buyer ID")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the buyer ID, for example the commercial registration number.';
                }
            }
        }
    }
}
