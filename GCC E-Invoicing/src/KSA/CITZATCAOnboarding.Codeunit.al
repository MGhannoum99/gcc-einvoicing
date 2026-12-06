namespace CloudIT.EInvoicing.KSA;

using CloudIT.EInvoicing.Core;
using Microsoft.Foundation.Company;
using System.Text;

/// <summary>
/// EGS onboarding (technical guideline 3.3): create the key in Key Vault, send the CSR with
/// the taxpayer's OTP for a compliance CSID, pass the compliance checks, then get the
/// production CSID. Renewal repeats the CSR step against the production endpoint.
/// </summary>
codeunit 70100018 "CIT ZATCA Onboarding"
{
    Access = Public;

    var
        Bytes: Codeunit "CIT Bytes";
        WrongStatusErr: Label 'EGS unit %1 must have status %2 for this step. Current status: %3.', Comment = '%1 = code, %2 = expected status, %3 = current status';

    procedure CreateKey(var EGSUnit: Record "CIT ZATCA EGS Unit")
    var
        Setup: Record "CIT ZATCA Setup";
        KeyVault: Codeunit "CIT Key Vault Client";
        KeyId: Text;
        PublicKeyInfo: List of [Integer];
    begin
        Setup.GetRecordOnce();
        InitKeyVault(Setup, KeyVault);
        KeyVault.CreateSecp256k1Key(KeyName(EGSUnit), Setup."HSM Protected Keys", KeyId, PublicKeyInfo);
        EGSUnit."Key ID" := CopyStr(KeyId, 1, MaxStrLen(EGSUnit."Key ID"));
        EGSUnit.Status := EGSUnit.Status::"Key Created";
        EGSUnit.Modify();
    end;

    procedure RequestComplianceCsid(var EGSUnit: Record "CIT ZATCA EGS Unit"; Otp: Text)
    var
        Setup: Record "CIT ZATCA Setup";
        CompanyInformation: Record "Company Information";
        KeyVault: Codeunit "CIT Key Vault Client";
        Csr: Codeunit "CIT ZATCA CSR";
        ApiClient: Codeunit "CIT ZATCA API Client";
        RequestId: Text;
        Token: Text;
        Secret: SecretText;
    begin
        CheckStatus(EGSUnit, EGSUnit.Status::"Key Created");
        Setup.GetRecordOnce();
        CompanyInformation.Get();
        InitKeyVault(Setup, KeyVault);
        ApiClient.RequestComplianceCsid(Setup, Otp,
            Csr.BuildForApi(EGSUnit, CompanyInformation."VAT Registration No.", Setup."Seller Name", EGSUnit.Code, KeyVault),
            RequestId, Token, Secret);
        EGSUnit."Compliance Request ID" := CopyStr(RequestId, 1, MaxStrLen(EGSUnit."Compliance Request ID"));
        EGSUnit.SetCertificate(false, DecodeToken(Token));
        EGSUnit.SetCsidSecret(false, Secret);
        EGSUnit.Status := EGSUnit.Status::"Compliance CSID";
        EGSUnit.Modify();
    end;

    procedure RequestProductionCsid(var EGSUnit: Record "CIT ZATCA EGS Unit")
    var
        Setup: Record "CIT ZATCA Setup";
        ApiClient: Codeunit "CIT ZATCA API Client";
        RequestId: Text;
        Token: Text;
        Secret: SecretText;
    begin
        CheckStatus(EGSUnit, EGSUnit.Status::"Compliance Checked");
        Setup.GetRecordOnce();
        ApiClient.RequestProductionCsid(Setup, EncodeToken(EGSUnit.GetCertificate(false)), EGSUnit.GetCsidSecret(false), EGSUnit."Compliance Request ID", RequestId, Token, Secret);
        EGSUnit.SetCertificate(true, DecodeToken(Token));
        EGSUnit.SetCsidSecret(true, Secret);
        EGSUnit.Status := EGSUnit.Status::Active;
        EGSUnit.Modify();
    end;

    /// <summary>Called by the compliance-check step once ZATCA accepts every required test document.</summary>
    procedure MarkComplianceChecked(var EGSUnit: Record "CIT ZATCA EGS Unit")
    begin
        CheckStatus(EGSUnit, EGSUnit.Status::"Compliance CSID");
        EGSUnit.Status := EGSUnit.Status::"Compliance Checked";
        EGSUnit.Modify();
    end;

    /// <summary>ZATCA's binarySecurityToken is Base64 of the Base64 certificate; we store the certificate once decoded.</summary>
    procedure DecodeToken(Token: Text): Text
    var
        Base64Convert: Codeunit "Base64 Convert";
    begin
        exit(Base64Convert.FromBase64(Token));
    end;

    procedure EncodeToken(CertificateBase64: Text): Text
    var
        Base64Convert: Codeunit "Base64 Convert";
    begin
        exit(Base64Convert.ToBase64(CertificateBase64));
    end;

    local procedure InitKeyVault(Setup: Record "CIT ZATCA Setup"; var KeyVault: Codeunit "CIT Key Vault Client")
    begin
        KeyVault.Initialize(Setup."Entra Tenant ID", Setup."Entra Client ID", Setup.GetClientSecret(), Setup."Key Vault URL");
    end;

    local procedure KeyName(EGSUnit: Record "CIT ZATCA EGS Unit"): Text
    begin
        // Key Vault names allow letters, digits and dashes.
        exit('zatca-' + LowerCase(DelChr(Format(EGSUnit.SystemId), '=', '{}')));
    end;

    local procedure CheckStatus(EGSUnit: Record "CIT ZATCA EGS Unit"; Expected: Enum "CIT ZATCA EGS Status")
    begin
        if EGSUnit.Status <> Expected then
            Error(WrongStatusErr, EGSUnit.Code, Expected, EGSUnit.Status);
    end;
}
