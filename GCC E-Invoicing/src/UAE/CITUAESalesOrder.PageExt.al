namespace CloudIT.EInvoicing.UAE;

using Microsoft.Sales.Document;

pageextension 70100205 "CIT UAE Sales Order" extends "Sales Order"
{
    layout
    {
        addafter("External Document No.")
        {
            field("CIT UAE Transaction Type"; Rec."CIT UAE Transaction Type") { ApplicationArea = All; }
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
