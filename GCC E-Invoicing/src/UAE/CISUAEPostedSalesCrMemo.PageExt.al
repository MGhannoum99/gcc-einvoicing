namespace CloudIT.EInvoicing.UAE;

using Microsoft.Sales.History;

pageextension 70827782 "CIS UAE Posted Sales Cr. Memo" extends "Posted Sales Credit Memo"
{
    actions
    {
        addlast(processing)
        {
            action(CISUAECheckEInvoice)
            {
                ApplicationArea = All;
                Caption = 'Check UAE e-invoice';
                ToolTip = 'Checks that this posted document has every field a UAE e-invoice needs, and lists what is missing.';
                Image = CheckRulesSyntax;

                trigger OnAction()
                var
                    ReadinessCheck: Codeunit "CIS UAE Readiness Check";
                begin
                    ReadinessCheck.CheckSalesCrMemo(Rec);
                end;
            }
        }
    }
}
