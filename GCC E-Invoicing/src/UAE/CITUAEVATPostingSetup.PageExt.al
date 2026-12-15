namespace CloudIT.EInvoicing.UAE;

using Microsoft.Finance.VAT.Setup;

pageextension 70827776 "CIT UAE VAT Posting Setup" extends "VAT Posting Setup"
{
    layout
    {
        addafter("VAT Calculation Type")
        {
            field("CIT UAE Tax Category"; Rec."CIT UAE Tax Category") { ApplicationArea = All; }
            field("CIT UAE Exemption Code"; Rec."CIT UAE Exemption Code") { ApplicationArea = All; }
            field("CIT UAE Exemption Reason"; Rec."CIT UAE Exemption Reason") { ApplicationArea = All; ToolTip = 'Specifies the exemption reason text shown with the exemption code.'; }
            field("CIT UAE RCM Goods Type"; Rec."CIT UAE RCM Goods Type") { ApplicationArea = All; }
        }
    }
}
