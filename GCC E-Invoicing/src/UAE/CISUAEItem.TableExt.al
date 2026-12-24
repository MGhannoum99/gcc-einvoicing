namespace CloudIT.EInvoicing.UAE;

using Microsoft.Inventory.Item;

tableextension 70827777 "CIS UAE Item" extends Item
{
    fields
    {
        field(70827775; "CIS UAE Item Type"; Enum "CIS UAE Item Type")
        {
            Caption = 'UAE item type';
            ToolTip = 'Specifies whether the item is goods, services or both on UAE e-invoices. Goods need an HS code. A service accounting code for services is optional.';
            DataClassification = CustomerContent;
        }
        field(70827776; "CIS UAE HS Code"; Code[20])
        {
            Caption = 'HS code';
            DataClassification = CustomerContent;
        }
        field(70827777; "CIS UAE Service Acc. Code"; Code[20])
        {
            Caption = 'Service accounting code';
            DataClassification = CustomerContent;
        }
    }
}
