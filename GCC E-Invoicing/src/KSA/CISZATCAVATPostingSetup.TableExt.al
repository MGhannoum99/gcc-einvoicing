namespace CloudIT.EInvoicing.KSA;

using Microsoft.Finance.VAT.Setup;

tableextension 70827577 "CIS ZATCA VAT Posting Setup" extends "VAT Posting Setup"
{
    fields
    {
        field(70827575; "CIS ZATCA VAT Category"; Code[2])
        {
            Caption = 'ZATCA VAT category';
            ToolTip = 'S = standard rate, Z = zero rated, E = exempt, O = out of scope.';
            DataClassification = CustomerContent;

            trigger OnValidate()
            var
                InvalidCategoryErr: Label 'The ZATCA VAT category must be S, Z, E or O.';
            begin
                if not ("CIS ZATCA VAT Category" in ['', 'S', 'Z', 'E', 'O']) then
                    Error(InvalidCategoryErr);
            end;
        }
        field(70827576; "CIS ZATCA Exemption Code"; Code[20])
        {
            Caption = 'ZATCA exemption reason code';
            ToolTip = 'VATEX-SA code, required for categories Z, E and O.';
            DataClassification = CustomerContent;
        }
        field(70827577; "CIS ZATCA Exemption Reason"; Text[250]) { Caption = 'ZATCA exemption reason'; DataClassification = CustomerContent; }
    }
}
