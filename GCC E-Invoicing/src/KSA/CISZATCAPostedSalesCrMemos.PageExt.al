namespace CloudIT.EInvoicing.KSA;

using Microsoft.Sales.History;

pageextension 70827583 "CIS ZATCA Posted Sales CMs" extends "Posted Sales Credit Memos"
{
    layout
    {
        addafter("Sell-to Customer Name")
        {
                field("CIS ZATCA Status"; Rec."CIS ZATCA Status") { ApplicationArea = All; ToolTip = 'Specifies ZATCA''s answer for this document: CLEARED, REPORTED, NOT_CLEARED or NOT_REPORTED. Blank means it has not been sent.'; }
        }
    }
}
