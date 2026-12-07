namespace CloudIT.EInvoicing.KSA;

table 70100000 "CIT ZATCA Setup"
{
    Caption = 'ZATCA Setup';
    DataClassification = CustomerContent;
    DataPerCompany = true;

    fields
    {
        field(1; "Primary Key"; Code[10])
        {
            Caption = 'Primary Key';
            AllowInCustomizations = Never;
        }
        field(10; Environment; Enum "CIT ZATCA Environment")
        {
            Caption = 'Environment';
        }
        field(20; "Key Vault URL"; Text[250])
        {
            Caption = 'Key Vault URL';
            ExtendedDatatype = URL;
        }
        field(21; "Entra Tenant ID"; Text[50])
        {
            Caption = 'Microsoft Entra tenant ID';
        }
        field(22; "Entra Client ID"; Text[50])
        {
            Caption = 'Microsoft Entra client ID';
        }
        field(23; "HSM Protected Keys"; Boolean)
        {
            Caption = 'HSM-protected keys';
            InitValue = true;
        }
        field(30; "Seller Name"; Text[250])
        {
            Caption = 'Seller name (as registered with ZATCA)';
        }
        field(31; "Seller Name Arabic"; Text[250])
        {
            Caption = 'Seller name in Arabic';
        }
        field(33; "Default EGS Unit"; Code[20])
        {
            Caption = 'Default EGS unit';
            TableRelation = "CIT ZATCA EGS Unit";
        }
        field(32; "Industry"; Text[100])
        {
            Caption = 'Industry (business category)';
        }
    }

    keys
    {
        key(PK; "Primary Key") { Clustered = true; }
    }

    var
        ClientSecretKeyTxt: Label 'CIT-ZATCA-KV-ClientSecret', Locked = true;

    procedure GetBaseUrl(): Text
    begin
        case Environment of
            Environment::Sandbox:
                exit('https://gw-fatoora.zatca.gov.sa/e-invoicing/developer-portal');
            Environment::Simulation:
                exit('https://gw-fatoora.zatca.gov.sa/e-invoicing/simulation');
            Environment::Production:
                exit('https://gw-fatoora.zatca.gov.sa/e-invoicing/core');
        end;
    end;

    /// <summary>Value for the CSR certificate template extension, per environment.</summary>
    procedure GetCertificateTemplateName(): Text
    begin
        case Environment of
            Environment::Sandbox:
                exit('TSTZATCA-Code-Signing');
            Environment::Simulation:
                exit('PREZATCA-Code-Signing');
            Environment::Production:
                exit('ZATCA-Code-Signing');
        end;
    end;

    procedure SetClientSecret(Secret: SecretText)
    begin
        IsolatedStorage.Set(ClientSecretKeyTxt, Secret, DataScope::Company);
    end;

    procedure HasClientSecret(): Boolean
    begin
        exit(IsolatedStorage.Contains(ClientSecretKeyTxt, DataScope::Company));
    end;

    procedure GetClientSecret() Secret: SecretText
    begin
        if IsolatedStorage.Get(ClientSecretKeyTxt, DataScope::Company, Secret) then;
    end;

    procedure GetRecordOnce()
    begin
        if not Get() then begin
            Init();
            Insert();
        end;
    end;
}
