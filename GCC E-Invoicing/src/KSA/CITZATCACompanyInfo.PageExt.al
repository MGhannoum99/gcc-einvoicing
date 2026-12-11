namespace CloudIT.EInvoicing.KSA;

using Microsoft.Foundation.Company;

pageextension 70100000 "CIT ZATCA Company Information" extends "Company Information"
{
    layout
    {
        addafter(General)
        {
            group(CITZATCA)
            {
                Caption = 'ZATCA e-invoicing (Saudi Arabia)';
                field("CIT ZATCA CR No."; Rec."CIT ZATCA CR No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the commercial registration number of the branch that issues the invoices, if it differs from Registration No. ZATCA uses Registration No. otherwise (seller ID, BT-29, scheme CRN).';
                }
                field("CIT ZATCA Building No."; Rec."CIT ZATCA Building No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the 4-digit building number of the national address.';
                }
                field("CIT ZATCA Additional No."; Rec."CIT ZATCA Additional No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the 4-digit additional number of the national address.';
                }
                field("CIT ZATCA District"; Rec."CIT ZATCA District")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the district of the national address.';
                }
            }
        }
    }
}
