namespace CloudIT.EInvoicing.UAE;

using Microsoft.Sales.Document;

pageextension 70100204 "CIT UAE Sales Credit Memo" extends "Sales Credit Memo"
{
    layout
    {
        addafter("External Document No.")
        {
            field("CIT UAE Transaction Type"; Rec."CIT UAE Transaction Type") { ApplicationArea = All; }
            field("CIT UAE Credit Reason"; Rec."CIT UAE Credit Reason") { ApplicationArea = All; }
            field("CIT UAE Orig. Invoice No."; Rec."CIT UAE Orig. Invoice No.") { ApplicationArea = All; }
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
