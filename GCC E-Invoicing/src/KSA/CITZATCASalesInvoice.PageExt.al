namespace CloudIT.EInvoicing.KSA;

using Microsoft.Sales.Document;

pageextension 70100005 "CIT ZATCA Sales Invoice" extends "Sales Invoice"
{
    layout
    {
        addafter("External Document No.")
        {
            field("CIT ZATCA Debit Note"; Rec."CIT ZATCA Debit Note")
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    // Save and refresh so the debit note fields become editable straight away;
                    // otherwise the first value typed into them can be lost.
                    CurrPage.Update(true);
                end;
            }
            field("CIT ZATCA Orig. Invoice No."; Rec."CIT ZATCA Orig. Invoice No.") { ApplicationArea = All; Editable = Rec."CIT ZATCA Debit Note"; }
            field(CITZATCAReasonCode; Rec."Reason Code") { ApplicationArea = All; ToolTip = 'Specifies the reason code for the debit note. Its description fills the ZATCA note reason.'; }
            field("CIT ZATCA Note Reason"; Rec."CIT ZATCA Note Reason")
            {
                ApplicationArea = All;
                Caption = 'ZATCA note reason';
                ToolTip = 'Specifies why the debit note is issued, for example Price increase. ZATCA requires it on every debit note.';
                Editable = Rec."CIT ZATCA Debit Note";
            }
        }
    }
}
