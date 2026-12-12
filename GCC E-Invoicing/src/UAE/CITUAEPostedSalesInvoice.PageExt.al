namespace CloudIT.EInvoicing.UAE;

using Microsoft.Sales.History;

pageextension 70100206 "CIT UAE Posted Sales Invoice" extends "Posted Sales Invoice"
{
    actions
    {
        addlast(processing)
        {
            action(CITUAECheckEInvoice)
            {
                ApplicationArea = All;
                Caption = 'Check UAE e-invoice';
                ToolTip = 'Checks that this posted document has every field a UAE e-invoice needs, and lists what is missing.';
                Image = CheckRulesSyntax;

                trigger OnAction()
                var
                    ReadinessCheck: Codeunit "CIT UAE Readiness Check";
                begin
                    ReadinessCheck.CheckSalesInvoice(Rec);
                end;
            }
        }
    }
}
