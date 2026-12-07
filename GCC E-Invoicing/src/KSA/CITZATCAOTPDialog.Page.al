namespace CloudIT.EInvoicing.KSA;

/// <summary>Asks for the one-time password from the Fatoora portal (123345 in the developer-portal sandbox).</summary>
page 70100002 "CIT ZATCA OTP Dialog"
{
    Caption = 'ZATCA one-time password';
    PageType = StandardDialog;

    layout
    {
        area(Content)
        {
            field(OtpField; Otp)
            {
                Caption = 'OTP';
                ToolTip = 'Specifies the OTP generated in the Fatoora portal for this EGS unit. In the developer-portal sandbox, use 123345.';
                ApplicationArea = All;
            }
        }
    }

    var
        Otp: Text[20];

    procedure GetOtp(): Text
    begin
        exit(Otp);
    end;
}
