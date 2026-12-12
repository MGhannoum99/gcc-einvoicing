namespace CloudIT.EInvoicing.KSA;

using Microsoft.Sales.History;

pageextension 70100008 "CIT ZATCA Posted Sales CMs" extends "Posted Sales Credit Memos"
{
    layout
    {
        addafter("Sell-to Customer Name")
        {
                field("CIT ZATCA Status"; Rec."CIT ZATCA Status") { ApplicationArea = All; ToolTip = 'Specifies ZATCA''s answer for this document: CLEARED, REPORTED, NOT_CLEARED or NOT_REPORTED. Blank means it has not been sent.'; }
        }
    }
}
