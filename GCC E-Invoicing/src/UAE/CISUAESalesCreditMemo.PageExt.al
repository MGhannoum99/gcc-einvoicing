namespace CloudIT.EInvoicing.UAE;

using Microsoft.Sales.Document;

pageextension 70827779 "CIS UAE Sales Credit Memo" extends "Sales Credit Memo"
{
    layout
    {
        addafter("External Document No.")
        {
            field("CIS UAE Transaction Type"; Rec."CIS UAE Transaction Type") { ApplicationArea = All; }
            field("CIS UAE Period Start"; Rec."CIS UAE Period Start") { ApplicationArea = All; Importance = Additional; }
            field("CIS UAE Period End"; Rec."CIS UAE Period End") { ApplicationArea = All; Importance = Additional; }
            field("CIS UAE Principal TRN"; Rec."CIS UAE Principal TRN") { ApplicationArea = All; Importance = Additional; }
            field("CIS UAE Beneficiary ID"; Rec."CIS UAE Beneficiary ID") { ApplicationArea = All; Importance = Additional; }
            field("CIS UAE Credit Reason"; Rec."CIS UAE Credit Reason") { ApplicationArea = All; }
            field("CIS UAE Orig. Invoice No."; Rec."CIS UAE Orig. Invoice No.") { ApplicationArea = All; }
        }
    }

    actions
    {
        addlast(processing)
        {
            action(CISUAECheckEInvoice)
            {
                ApplicationArea = All;
                Caption = 'Check UAE e-invoice';
                ToolTip = 'Checks that this document has every field a UAE e-invoice needs, and lists what is missing.';
                Image = CheckRulesSyntax;

                trigger OnAction()
                var
                    ReadinessCheck: Codeunit "CIS UAE Readiness Check";
                begin
                    ReadinessCheck.CheckSalesHeader(Rec);
                end;
            }
        }
    }
}
