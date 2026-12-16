namespace CloudIT.EInvoicing.KSA;

using Microsoft.Sales.Customer;

pageextension 70827576 "CIS ZATCA Customer Card" extends "Customer Card"
{
    layout
    {
        addlast(Invoicing)
        {
            group(CISZATCA)
            {
                Caption = 'ZATCA e-invoicing (Saudi Arabia)';
                field("CIS ZATCA Simplified"; Rec."CIS ZATCA Simplified")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies whether invoices to this customer are simplified (B2C, reported) instead of standard (B2B, cleared).';
                }
                field("CIS ZATCA Building No."; Rec."CIS ZATCA Building No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the 4-digit building number of the customer''s national address.';
                }
                field("CIS ZATCA Additional No."; Rec."CIS ZATCA Additional No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the additional number of the customer''s national address.';
                }
                field("CIS ZATCA District"; Rec."CIS ZATCA District")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the district of the customer''s national address.';
                }
                field("CIS ZATCA Buyer ID Scheme"; Rec."CIS ZATCA Buyer ID Scheme")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the scheme of the buyer ID, for example CRN, NAT or TIN.';
                }
                field("CIS ZATCA Buyer ID"; Rec."CIS ZATCA Buyer ID")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the buyer ID, for example the commercial registration number.';
                }
            }
        }
    }
}
