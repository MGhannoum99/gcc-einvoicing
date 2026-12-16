namespace CloudIT.EInvoicing.UAE;

using Microsoft.Sales.Customer;

pageextension 70827775 "CIS UAE Customer Card" extends "Customer Card"
{
    layout
    {
        addlast(Invoicing)
        {
            group(CISUAEEInvoicing)
            {
                Caption = 'UAE e-invoicing';
                field("CIS UAE Buyer Status"; Rec."CIS UAE Buyer Status") { ApplicationArea = All; }
                field("CIS UAE TIN"; Rec."CIS UAE TIN") { ApplicationArea = All; }
                field("CIS UAE Legal Reg. Type"; Rec."CIS UAE Legal Reg. Type") { ApplicationArea = All; ToolTip = 'Specifies the type of the customer''s legal registration: trade license, Emirates ID, passport or cabinet decision.'; }
                field("CIS UAE Legal Reg. ID"; Rec."CIS UAE Legal Reg. ID") { ApplicationArea = All; }
                field("CIS UAE Legal Reg. Authority"; Rec."CIS UAE Legal Reg. Authority") { ApplicationArea = All; ToolTip = 'Specifies the trade license issuing authority, or the ISO country code of the passport.'; }
                field("CIS UAE Emirate"; Rec."CIS UAE Emirate") { ApplicationArea = All; }
                field("CIS UAE Transaction Type"; Rec."CIS UAE Transaction Type") { ApplicationArea = All; }
            }
        }
    }
}
