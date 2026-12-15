namespace CloudIT.EInvoicing.UAE;

/// <summary>Per-company UAE e-invoicing setup: seller identity and the ASP connection.</summary>
table 70827775 "CIT UAE Setup"
{
    Caption = 'UAE E-Invoicing Setup';
    DataClassification = CustomerContent;
    DataPerCompany = true;

    fields
    {
        field(1; "Primary Key"; Code[10])
        {
            Caption = 'Primary Key';
            AllowInCustomizations = Never;
        }
        field(10; "Seller TIN"; Code[10])
        {
            Caption = 'Seller TIN';
            ToolTip = 'Specifies the 10-digit Tax Identification Number (the first 10 digits of the Corporate Tax TRN). It is the seller''s electronic address (0235 scheme).';
        }
        field(11; "Seller Legal Reg. Type"; Enum "CIT UAE Legal Reg. Type")
        {
            Caption = 'Seller legal registration type';
        }
        field(12; "Seller Legal Reg. ID"; Text[50])
        {
            Caption = 'Seller legal registration ID';
            ToolTip = 'Specifies the trade license, Emirates ID, passport or cabinet decision number.';
        }
        field(13; "Seller Legal Reg. Authority"; Text[100])
        {
            Caption = 'Issuing authority or passport country';
            ToolTip = 'Specifies the trade license issuing authority (for TL) or the ISO country code of the passport (for PAS).';
        }
        field(14; "Seller Emirate"; Code[3])
        {
            Caption = 'Seller emirate';
            ToolTip = 'Specifies the emirate code of the seller address: AUH, DXB, SHJ, UAQ, FUJ, AJM or RAK.';
        }
        field(15; "Payment Means Code"; Code[10])
        {
            Caption = 'Default payment means code';
            ToolTip = 'Specifies the UNCL 4461 payment means code, for example 30 (credit transfer, needs the company IBAN), 10 (cash) or 48 (card).';
            InitValue = '30';
        }
        field(20; ASP; Enum "CIT UAE ASP")
        {
            Caption = 'Accredited Service Provider';

            trigger OnValidate()
            var
                PageroAdapter: Codeunit "CIT UAE Pagero Adapter";
            begin
                if (ASP = ASP::Pagero) and (xRec.ASP <> ASP::Pagero) then
                    PageroAdapter.SetDefaults(Rec);
            end;
        }
        field(21; "ASP Environment"; Enum "CIT UAE ASP Environment")
        {
            Caption = 'ASP environment';
        }
        field(22; "ASP API URL"; Text[250])
        {
            Caption = 'ASP API URL';
            ExtendedDatatype = URL;
        }
        field(23; "ASP Client ID"; Text[100])
        {
            Caption = 'ASP client or account ID';
        }
        field(24; "ASP Company ID"; Text[100])
        {
            Caption = 'ASP company or participant ID';
            ToolTip = 'Specifies the ID the ASP gave this company, if the ASP uses one in its API.';
        }
        field(25; "ASP Authorize URL"; Text[250])
        {
            Caption = 'ASP sign-in (authorize) URL';
            ToolTip = 'Specifies the OAuth authorization URL of the ASP, for ASPs where a user signs in to connect Business Central.';
            ExtendedDatatype = URL;
        }
        field(26; "ASP Token URL"; Text[250])
        {
            Caption = 'ASP token URL';
            ToolTip = 'Specifies the OAuth token URL of the ASP.';
            ExtendedDatatype = URL;
        }
        field(27; "ASP Redirect URL"; Text[250])
        {
            Caption = 'ASP redirect URL';
            ToolTip = 'Specifies the redirect URL registered with the ASP for this client. After sign-in, the browser opens this URL with the authorization code in it.';
            ExtendedDatatype = URL;
        }
        field(28; "ASP Inbound API URL"; Text[250])
        {
            Caption = 'ASP inbound document API URL';
            ToolTip = 'Specifies the base URL of the ASP API that lists and downloads received documents, if it differs from the ASP API URL.';
            ExtendedDatatype = URL;
        }
        field(30; "Receive Incoming Documents"; Boolean)
        {
            Caption = 'Receive supplier e-invoices';
            InitValue = true;
        }
    }

    keys
    {
        key(PK; "Primary Key") { Clustered = true; }
    }

    var
        ApiSecretKeyTxt: Label 'CIT-UAE-ASP-ApiSecret', Locked = true;

    procedure SetApiSecret(Secret: SecretText)
    begin
        IsolatedStorage.Set(ApiSecretKeyTxt, Secret, DataScope::Company);
    end;

    procedure HasApiSecret(): Boolean
    begin
        exit(IsolatedStorage.Contains(ApiSecretKeyTxt, DataScope::Company));
    end;

    procedure GetApiSecret() Secret: SecretText
    begin
        if IsolatedStorage.Get(ApiSecretKeyTxt, DataScope::Company, Secret) then;
    end;

    procedure GetRecordOnce()
    begin
        if not Get() then begin
            Init();
            Insert();
        end;
    end;
}
