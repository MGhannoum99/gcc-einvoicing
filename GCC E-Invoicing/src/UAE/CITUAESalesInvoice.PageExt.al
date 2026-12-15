namespace CloudIT.EInvoicing.UAE;

using Microsoft.Sales.Document;

pageextension 70827778 "CIT UAE Sales Invoice" extends "Sales Invoice"
{
    layout
    {
        addafter("External Document No.")
        {
            field("CIT UAE Transaction Type"; Rec."CIT UAE Transaction Type") { ApplicationArea = All; }
            field("CIT UAE Period Start"; Rec."CIT UAE Period Start") { ApplicationArea = All; Importance = Additional; }
            field("CIT UAE Period End"; Rec."CIT UAE Period End") { ApplicationArea = All; Importance = Additional; }
            field("CIT UAE Principal TRN"; Rec."CIT UAE Principal TRN") { ApplicationArea = All; Importance = Additional; }
            field("CIT UAE Beneficiary ID"; Rec."CIT UAE Beneficiary ID") { ApplicationArea = All; Importance = Additional; }
        }
    }

    actions
    {
        addlast(processing)
        {
            action(CITUAECheckEInvoice)
            {
                ApplicationArea = All;
                Caption = 'Check UAE e-invoice';
                ToolTip = 'Checks that this document has every field a UAE e-invoice needs, and lists what is missing.';
                Image = CheckRulesSyntax;

                trigger OnAction()
                var
                    ReadinessCheck: Codeunit "CIT UAE Readiness Check";
                begin
                    ReadinessCheck.CheckSalesHeader(Rec);
                end;
            }
        }
    }
}
