namespace CloudIT.EInvoicing.UAE;

using Microsoft.Inventory.Item;

tableextension 70827777 "CIT UAE Item" extends Item
{
    fields
    {
        field(70827775; "CIT UAE Item Type"; Enum "CIT UAE Item Type")
        {
            Caption = 'UAE item type';
            ToolTip = 'Specifies whether the item is goods, services or both on UAE e-invoices. Goods need an HS code and services a service accounting code.';
            DataClassification = CustomerContent;
        }
        field(70827776; "CIT UAE HS Code"; Code[20])
        {
            Caption = 'HS code';
            DataClassification = CustomerContent;
        }
        field(70827777; "CIT UAE Service Acc. Code"; Code[20])
        {
            Caption = 'Service accounting code';
            DataClassification = CustomerContent;
        }
    }
}
