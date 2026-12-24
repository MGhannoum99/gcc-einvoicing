namespace CloudIT.EInvoicing.UAE;

using Microsoft.Inventory.Item;

pageextension 70827777 "CIS UAE Item Card" extends "Item Card"
{
    layout
    {
        addlast(Item)
        {
            group(CISUAEEInvoicing)
            {
                Caption = 'UAE e-invoicing';
                field("CIS UAE Item Type"; Rec."CIS UAE Item Type") { ApplicationArea = All; }
                field("CIS UAE HS Code"; Rec."CIS UAE HS Code") { ApplicationArea = All; ToolTip = 'Specifies the Harmonized System code of the goods.'; }
                field("CIS UAE Service Acc. Code"; Rec."CIS UAE Service Acc. Code") { ApplicationArea = All; ToolTip = 'Specifies the service accounting code (SAC) of the service. Optional; sent when filled in.'; }
            }
        }
    }
}
