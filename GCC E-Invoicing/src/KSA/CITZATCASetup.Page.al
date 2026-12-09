namespace CloudIT.EInvoicing.KSA;

page 70100000 "CIT ZATCA Setup"
{
    Caption = 'ZATCA Setup';
    PageType = Card;
    SourceTable = "CIT ZATCA Setup";
    ApplicationArea = All;
    UsageCategory = Administration;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                Caption = 'General';
                field(Environment; Rec.Environment) { ToolTip = 'Specifies which Fatoora environment to use: developer portal sandbox, simulation or production.'; }
                field("Seller Name"; Rec."Seller Name") { ToolTip = 'Specifies the seller name exactly as registered with ZATCA.'; }
                field("Seller Name Arabic"; Rec."Seller Name Arabic") { ToolTip = 'Specifies the seller name in Arabic for the invoice layouts.'; }
                field(Industry; Rec.Industry) { ToolTip = 'Specifies the industry sent in the certificate request.'; }
                field("Default EGS Unit"; Rec."Default EGS Unit") { ToolTip = 'Specifies the EGS unit that signs invoices from this company.'; }
            }
            group(KeyVault)
            {
                Caption = 'Azure Key Vault';
                field("Key Vault URL"; Rec."Key Vault URL") { ToolTip = 'Specifies the Key Vault that holds the signing keys, for example https://myvault.vault.azure.net.'; }
                field("Entra Tenant ID"; Rec."Entra Tenant ID") { ToolTip = 'Specifies the Microsoft Entra tenant of the Key Vault.'; }
                field("Entra Client ID"; Rec."Entra Client ID") { ToolTip = 'Specifies the app registration that may sign with the keys.'; }
                field(ClientSecret; ClientSecretInput)
                {
                    Caption = 'Client secret';
                    ToolTip = 'Specifies the client secret Value (not the Secret ID) of the app registration. It is stored in isolated storage; the field shows dots once a secret is stored.';
                    ExtendedDatatype = Masked;

                    trigger OnValidate()
                    begin
                        if ClientSecretInput = StoredPlaceholderTxt then
                            exit;
                        Rec.SetClientSecret(ClientSecretInput);
                        ShowSecretState();
                    end;
                }
                field(ClientSecretStored; ClientSecretStored)
                {
                    Caption = 'Client secret stored';
                    ToolTip = 'Specifies whether a client secret is stored for this company.';
                    Editable = false;
                }
                field("HSM Protected Keys"; Rec."HSM Protected Keys") { ToolTip = 'Specifies whether new keys are HSM-protected (Key Vault Premium).'; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(CheckMasterData)
            {
                Caption = 'Check master data';
                ToolTip = 'Check the seller data ZATCA needs: VAT number, commercial registration number and national address.';
                Image = CheckList;

                trigger OnAction()
                var
                    Readiness: Codeunit "CIT ZATCA Readiness";
                begin
                    Readiness.ShowSellerReadiness();
                end;
            }
        }
        area(Navigation)
        {
            action(EGSUnits)
            {
                Caption = 'EGS Units';
                ToolTip = 'Open the EGS units registered with ZATCA.';
                Image = Setup;
                RunObject = page "CIT ZATCA EGS Units";
            }
        }
    }

    var
        ClientSecretInput: Text;
        ClientSecretStored: Boolean;
        StoredPlaceholderTxt: Label '********', Locked = true;

    trigger OnOpenPage()
    begin
        Rec.GetRecordOnce();
        ShowSecretState();
    end;

    /// <summary>The secret itself never comes back to the page: the field shows a placeholder when one is stored.</summary>
    local procedure ShowSecretState()
    begin
        ClientSecretStored := Rec.HasClientSecret();
        if ClientSecretStored then
            ClientSecretInput := StoredPlaceholderTxt
        else
            ClientSecretInput := '';
    end;
}
