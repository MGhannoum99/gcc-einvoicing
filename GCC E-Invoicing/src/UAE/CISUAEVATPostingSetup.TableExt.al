namespace CloudIT.EInvoicing.UAE;

using Microsoft.Finance.VAT.Setup;

tableextension 70827776 "CIS UAE VAT Posting Setup" extends "VAT Posting Setup"
{
    fields
    {
        field(70827775; "CIS UAE Tax Category"; Code[2])
        {
            Caption = 'UAE tax category';
            ToolTip = 'Specifies the PINT AE tax category: S standard, Z zero rated, E exempt, O out of scope, AE reverse charge, N profit margin scheme. If blank, AE is used for reverse charge VAT and S when VAT % is above zero.';
            DataClassification = CustomerContent;
        }
        field(70827776; "CIS UAE Exemption Code"; Code[20])
        {
            Caption = 'UAE exemption reason code';
            ToolTip = 'Specifies the exemption reason code for category E, for example DL8.46.2 (residential units).';
            DataClassification = CustomerContent;
        }
        field(70827777; "CIS UAE Exemption Reason"; Text[250])
        {
            Caption = 'UAE exemption reason';
            DataClassification = CustomerContent;
        }
        field(70827778; "CIS UAE RCM Goods Type"; Code[20])
        {
            Caption = 'UAE reverse charge goods type';
            ToolTip = 'Specifies the type of goods under the domestic reverse charge (BTAE-09): DL8.48.8.1 gold and diamonds, DL8.48.8.2 electronic devices, DL8.48.8.3 metal scrap, DL8.48.3.1 crude or refined oil, DL8.48.3.2 natural gas, DL8.48.3.3 pure hydrocarbons.';
            DataClassification = CustomerContent;
        }
    }
}
