namespace CloudIT.EInvoicing.KSA;

using Microsoft.Sales.Document;

pageextension 70827580 "CIS ZATCA Sales Invoice" extends "Sales Invoice"
{
    layout
    {
        addafter("External Document No.")
        {
            field("CIS ZATCA Debit Note"; Rec."CIS ZATCA Debit Note")
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    // Save and refresh so the debit note fields become editable straight away;
                    // otherwise the first value typed into them can be lost.
                    CurrPage.Update(true);
                end;
            }
            field("CIS ZATCA Orig. Invoice No."; Rec."CIS ZATCA Orig. Invoice No.") { ApplicationArea = All; Editable = Rec."CIS ZATCA Debit Note"; }
            field(CISZATCAReasonCode; Rec."Reason Code") { ApplicationArea = All; ToolTip = 'Specifies the reason code for the debit note. Its description fills the ZATCA note reason.'; }
            field("CIS ZATCA Note Reason"; Rec."CIS ZATCA Note Reason")
            {
                ApplicationArea = All;
                Caption = 'ZATCA note reason';
                ToolTip = 'Specifies why the debit note is issued, for example Price increase. ZATCA requires it on every debit note.';
                Editable = Rec."CIS ZATCA Debit Note";
            }
        }
    }
}
