namespace CloudIT.EInvoicing.UAE;

using Microsoft.Finance.VAT.Setup;

pageextension 70827776 "CIS UAE VAT Posting Setup" extends "VAT Posting Setup"
{
    layout
    {
        addafter("VAT Calculation Type")
        {
            field("CIS UAE Tax Category"; Rec."CIS UAE Tax Category") { ApplicationArea = All; }
            field("CIS UAE Exemption Code"; Rec."CIS UAE Exemption Code") { ApplicationArea = All; }
            field("CIS UAE Exemption Reason"; Rec."CIS UAE Exemption Reason") { ApplicationArea = All; ToolTip = 'Specifies the exemption reason text shown with the exemption code.'; }
            field("CIS UAE RCM Goods Type"; Rec."CIS UAE RCM Goods Type") { ApplicationArea = All; }
        }
    }
}
