namespace CloudIT.EInvoicing.UAE;

using Microsoft.Inventory.Item;

pageextension 70100202 "CIT UAE Item Card" extends "Item Card"
{
    layout
    {
        addlast(Item)
        {
            group(CITUAEEInvoicing)
            {
                Caption = 'UAE e-invoicing';
                field("CIT UAE Item Type"; Rec."CIT UAE Item Type") { ApplicationArea = All; }
                field("CIT UAE HS Code"; Rec."CIT UAE HS Code") { ApplicationArea = All; ToolTip = 'Specifies the Harmonized System code of the goods.'; }
                field("CIT UAE Service Acc. Code"; Rec."CIT UAE Service Acc. Code") { ApplicationArea = All; ToolTip = 'Specifies the service accounting code (SAC) of the service.'; }
            }
        }
    }
}
