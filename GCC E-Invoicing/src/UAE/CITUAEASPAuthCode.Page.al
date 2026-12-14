namespace CloudIT.EInvoicing.UAE;

/// <summary>Asks for the authorization code that the ASP adds to the redirect URL after sign-in.</summary>
page 70100203 "CIT UAE ASP Auth Code"
{
    Caption = 'Connect to ASP';
    PageType = StandardDialog;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            label(Instructions)
            {
                Caption = 'Sign in to the ASP in the browser tab that opened. When it sends you to the redirect page, copy the whole address from the address bar, or only the value after code=, and paste it here.';
            }
            field(AuthCode; AuthCodeInput)
            {
                Caption = 'Address or code';
                ToolTip = 'Specifies the redirect address shown after sign-in, or only its code value.';
                ExtendedDatatype = Masked;
            }
        }
    }

    var
        AuthCodeInput: Text;

    /// <summary>The code value, also when the whole redirect address was pasted.</summary>
    procedure GetAuthCode(): Text
    var
        AuthCodeValue: Text;
        Position: Integer;
    begin
        AuthCodeValue := AuthCodeInput.Trim();
        Position := AuthCodeValue.IndexOf('code=');
        if Position > 0 then begin
            AuthCodeValue := AuthCodeValue.Substring(Position + StrLen('code='));
            Position := AuthCodeValue.IndexOf('&');
            if Position > 0 then
                AuthCodeValue := AuthCodeValue.Substring(1, Position - 1);
        end;
        exit(AuthCodeValue);
    end;
}
