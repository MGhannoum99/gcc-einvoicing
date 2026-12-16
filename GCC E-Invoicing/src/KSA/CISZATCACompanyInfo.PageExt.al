namespace CloudIT.EInvoicing.KSA;

using Microsoft.Foundation.Company;

pageextension 70827575 "CIS ZATCA Company Information" extends "Company Information"
{
    layout
    {
        addafter(General)
        {
            group(CISZATCA)
            {
                Caption = 'ZATCA e-invoicing (Saudi Arabia)';
                field("CIS ZATCA CR No."; Rec."CIS ZATCA CR No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the commercial registration number of the branch that issues the invoices, if it differs from Registration No. ZATCA uses Registration No. otherwise (seller ID, BT-29, scheme CRN).';
                }
                field("CIS ZATCA Building No."; Rec."CIS ZATCA Building No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the 4-digit building number of the national address.';
                }
                field("CIS ZATCA Additional No."; Rec."CIS ZATCA Additional No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the 4-digit additional number of the national address.';
                }
                field("CIS ZATCA District"; Rec."CIS ZATCA District")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the district of the national address.';
                }
            }
        }
    }
}
