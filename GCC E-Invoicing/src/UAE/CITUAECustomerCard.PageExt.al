namespace CloudIT.EInvoicing.UAE;

using Microsoft.Sales.Customer;

pageextension 70100200 "CIT UAE Customer Card" extends "Customer Card"
{
    layout
    {
        addlast(Invoicing)
        {
            group(CITUAEEInvoicing)
            {
                Caption = 'UAE e-invoicing';
                field("CIT UAE Buyer Status"; Rec."CIT UAE Buyer Status") { ApplicationArea = All; }
                field("CIT UAE TIN"; Rec."CIT UAE TIN") { ApplicationArea = All; }
                field("CIT UAE Legal Reg. Type"; Rec."CIT UAE Legal Reg. Type") { ApplicationArea = All; ToolTip = 'Specifies the type of the customer''s legal registration: trade license, Emirates ID, passport or cabinet decision.'; }
                field("CIT UAE Legal Reg. ID"; Rec."CIT UAE Legal Reg. ID") { ApplicationArea = All; }
                field("CIT UAE Legal Reg. Authority"; Rec."CIT UAE Legal Reg. Authority") { ApplicationArea = All; ToolTip = 'Specifies the trade license issuing authority, or the ISO country code of the passport.'; }
                field("CIT UAE Emirate"; Rec."CIT UAE Emirate") { ApplicationArea = All; }
                field("CIT UAE Transaction Type"; Rec."CIT UAE Transaction Type") { ApplicationArea = All; }
            }
        }
    }
}
