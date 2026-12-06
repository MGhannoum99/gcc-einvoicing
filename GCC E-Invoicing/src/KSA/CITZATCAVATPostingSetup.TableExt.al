namespace CloudIT.EInvoicing.KSA;

using Microsoft.Finance.VAT.Setup;

tableextension 70100002 "CIT ZATCA VAT Posting Setup" extends "VAT Posting Setup"
{
    fields
    {
        field(70100000; "CIT ZATCA VAT Category"; Code[2])
        {
            Caption = 'ZATCA VAT category';
            ToolTip = 'S = standard rate, Z = zero rated, E = exempt, O = out of scope.';
            DataClassification = CustomerContent;
        }
        field(70100001; "CIT ZATCA Exemption Code"; Code[20])
        {
            Caption = 'ZATCA exemption reason code';
            ToolTip = 'VATEX-SA code, required for categories Z, E and O.';
            DataClassification = CustomerContent;
        }
        field(70100002; "CIT ZATCA Exemption Reason"; Text[250]) { Caption = 'ZATCA exemption reason'; DataClassification = CustomerContent; }
    }
}
