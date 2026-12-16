namespace CloudIT.EInvoicing.KSA;

using Microsoft.Finance.VAT.Setup;

/// <summary>
/// Shows the ZATCA VAT category and exemption reason on VAT Posting Setup, so each
/// combination can be tagged S, Z, E or O. A blank category is sent as S.
/// </summary>
pageextension 70827584 "CIS ZATCA VAT Posting Setup" extends "VAT Posting Setup"
{
    layout
    {
        addafter("VAT %")
        {
            field("CIS ZATCA VAT Category"; Rec."CIS ZATCA VAT Category")
            {
                ApplicationArea = All;
                ToolTip = 'Specifies the ZATCA VAT category: S = standard rate, Z = zero rated, E = exempt, O = out of scope. Blank is sent as S.';
            }
            field("CIS ZATCA Exemption Code"; Rec."CIS ZATCA Exemption Code")
            {
                ApplicationArea = All;
                ToolTip = 'Specifies the VATEX-SA exemption reason code. Required for categories Z, E and O.';
            }
            field("CIS ZATCA Exemption Reason"; Rec."CIS ZATCA Exemption Reason")
            {
                ApplicationArea = All;
                ToolTip = 'Specifies the exemption reason text printed on the e-invoice. Required for categories Z, E and O.';
            }
        }
    }
}
