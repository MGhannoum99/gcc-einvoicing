namespace CloudIT.EInvoicing.KSA;

using CloudIT.EInvoicing.Core;
using Microsoft.Foundation.Company;
using System.Text;
using System.Utilities;

/// <summary>
/// EGS onboarding (technical guideline 3.3): create the key in Key Vault, send the CSR with
/// the taxpayer's OTP for a compliance CSID, pass the compliance checks, then get the
/// production CSID. Renewal repeats the CSR step against the production endpoint.
/// </summary>
codeunit 70827593 "CIS ZATCA Onboarding"
{
    Access = Public;

    var
        SellerIssuesQst: Label 'ZATCA will return warnings for this seller data:\%1\Run the compliance checks anyway?', Comment = '%1 = list of issues';
        GatewayDownErr: Label 'ZATCA did not answer or is limiting requests right now, so the compliance checks stopped. Nothing was lost: wait a few minutes and run the compliance checks again.\%1', Comment = '%1 = one line per document sent';
        ComplianceFailedErr: Label 'ZATCA did not accept all compliance documents:\%1', Comment = '%1 = one line per document';
        CompliancePassedMsg: Label 'All compliance documents passed. You can now get the production CSID.\%1', Comment = '%1 = one line per document';
        ComplianceLineTxt: Label '%1: HTTP %2 %3 %4', Comment = '%1 = document, %2 = status code, %3 = validation status, %4 = messages', Locked = true;
        BuyerVatTxt: Label '399999999800003', Locked = true;
        InitialPihTxt: Label 'NWZlY2ViNjZmZmM4NmYzOGQ5NTI3ODZjNmQ2OTZjNzljMmRiYzIzOWRkNGU5MWI0NjcyOWQ3M2EyN2ZiNTdlOQ==', Locked = true;
        ComplianceCsidMsg: Label 'EGS unit %1 received its compliance CSID. Next, run the compliance checks.', Comment = '%1 = EGS unit code';
        ProductionCsidMsg: Label 'EGS unit %1 received its production CSID and is now active. You can send invoices to ZATCA.', Comment = '%1 = EGS unit code';
        WrongComplianceStatusErr: Label 'EGS unit %1 must have status %2 or %3 for this step. Current status: %4.', Comment = '%1 = code, %2 and %3 = allowed statuses, %4 = current status';
        RenewedMsg: Label 'EGS unit %1 has a renewed production CSID, valid until %2. Invoicing continues with the same invoice counter.', Comment = '%1 = EGS unit code, %2 = new expiry date and time';
        WrongStatusErr: Label 'EGS unit %1 must have status %2 for this step. Current status: %3.', Comment = '%1 = code, %2 = expected status, %3 = current status';

    procedure CreateKey(var EGSUnit: Record "CIS ZATCA EGS Unit")
    var
        Setup: Record "CIS ZATCA Setup";
        KeyVault: Codeunit "CIS Key Vault Client";
        KeyId: Text;
        PublicKeyInfo: List of [Integer];
        KeyInUseErr: Label 'EGS unit %1 already has status %2. A new signing key would no longer match its certificate, so it would have to be onboarded again with a new OTP. To onboard in another environment, create a new EGS unit instead.', Comment = '%1 = code, %2 = status';
        ReplaceExpiredKeyQst: Label 'EGS unit %1 has expired. Create a new signing key? It must then be onboarded again with a new OTP.', Comment = '%1 = code';
    begin
        EGSUnit.MarkExpiredIfNeeded();
        // A new key makes the unit's certificate useless, so only allow it before onboarding or after expiry.
        if EGSUnit.Status in [EGSUnit.Status::"Compliance CSID", EGSUnit.Status::"Compliance Checked", EGSUnit.Status::Active] then
            Error(KeyInUseErr, EGSUnit.Code, EGSUnit.Status);
        if EGSUnit.Status = EGSUnit.Status::Expired then
            if not Confirm(ReplaceExpiredKeyQst, false, EGSUnit.Code) then
                exit;
        Setup.GetRecordOnce();
        InitKeyVault(Setup, KeyVault);
        KeyVault.CreateSecp256k1Key(KeyName(EGSUnit), Setup."HSM Protected Keys", KeyId, PublicKeyInfo);
        EGSUnit."Key ID" := CopyStr(KeyId, 1, MaxStrLen(EGSUnit."Key ID"));
        EGSUnit.Status := EGSUnit.Status::"Key Created";
        EGSUnit.Modify();
    end;

    procedure RequestComplianceCsid(var EGSUnit: Record "CIS ZATCA EGS Unit"; Otp: Text)
    var
        Setup: Record "CIS ZATCA Setup";
        CompanyInformation: Record "Company Information";
        KeyVault: Codeunit "CIS Key Vault Client";
        Csr: Codeunit "CIS ZATCA CSR";
        ApiClient: Codeunit "CIS ZATCA API Client";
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
        EGSUnit.Environment := Setup.Environment;
        EGSUnit.Status := EGSUnit.Status::"Compliance CSID";
        EGSUnit.Modify();
        Message(ComplianceCsidMsg, EGSUnit.Code);
    end;

    procedure RequestProductionCsid(var EGSUnit: Record "CIS ZATCA EGS Unit")
    var
        Setup: Record "CIS ZATCA Setup";
        ApiClient: Codeunit "CIS ZATCA API Client";
        RequestId: Text;
        Token: Text;
        Secret: SecretText;
    begin
        CheckStatus(EGSUnit, EGSUnit.Status::"Compliance Checked");
        EGSUnit.CheckEnvironment();
        Setup.GetRecordOnce();
        ApiClient.RequestProductionCsid(Setup, EncodeToken(EGSUnit.GetCertificate(false)), EGSUnit.GetCsidSecret(false), EGSUnit."Compliance Request ID", RequestId, Token, Secret);
        EGSUnit.Status := EGSUnit.Status::Active;
        StoreProductionCsid(EGSUnit, DecodeToken(Token), Secret);
        Message(ProductionCsidMsg, EGSUnit.Code);
    end;

    /// <summary>
    /// Renews the production CSID of an active unit before it expires (guideline 3.2.2): a new CSR (same
    /// signing key) goes to PATCH /production/csids with the taxpayer's OTP, authenticated with the current
    /// production CSID. ZATCA answers HTTP 428 NOT_COMPLIANT with a compliance CSID, so the unit then passes
    /// the compliance checks with it and requests the production CSID, as in first onboarding.
    /// The unit stays Active on its current certificate the whole time, so invoicing continues, and the ICV
    /// and PIH chain continue unchanged. The compliance CSID is kept with "Renewal Pending", so if a later
    /// step fails, running the action again resumes without a new OTP.
    /// </summary>
    procedure RenewProductionCsid(var EGSUnit: Record "CIS ZATCA EGS Unit"; Otp: Text)
    var
        Setup: Record "CIS ZATCA Setup";
        CompanyInformation: Record "Company Information";
        KeyVault: Codeunit "CIS Key Vault Client";
        Csr: Codeunit "CIS ZATCA CSR";
        ApiClient: Codeunit "CIS ZATCA API Client";
        Summary: TextBuilder;
        RequestId: Text;
        Token: Text;
        Secret: SecretText;
        NeedsComplianceChecks: Boolean;
        GatewayDown: Boolean;
        ExpiredErr: Label 'The production CSID of EGS unit %1 has expired, and ZATCA only renews a CSID that is still valid. Create a new signing key and onboard the unit again with a new OTP.', Comment = '%1 = EGS unit code';
        NoOtpErr: Label 'Enter the OTP from the Fatoora portal to renew the CSID.';
        RenewalChecksFailedErr: Label 'ZATCA did not accept all compliance documents for the renewal. EGS unit %1 keeps its current production CSID, so invoicing continues. Run Renew production CSID again to retry the checks without a new OTP.\%2', Comment = '%1 = EGS unit code, %2 = one line per document';
    begin
        if EGSUnit.MarkExpiredIfNeeded() then begin
            Commit();
            Error(ExpiredErr, EGSUnit.Code);
        end;
        CheckStatus(EGSUnit, EGSUnit.Status::Active);
        EGSUnit.CheckEnvironment();
        Setup.GetRecordOnce();
        InitKeyVault(Setup, KeyVault);

        if not EGSUnit."Renewal Pending" then begin
            if DelChr(Otp, '=', ' ') = '' then
                Error(NoOtpErr);
            CompanyInformation.Get();
            ApiClient.RenewProductionCsid(Setup, Otp,
                Csr.BuildForApi(EGSUnit, CompanyInformation."VAT Registration No.", Setup."Seller Name", EGSUnit.Code, KeyVault),
                EncodeToken(EGSUnit.GetCertificate(true)), EGSUnit.GetCsidSecret(true),
                RequestId, Token, Secret, NeedsComplianceChecks);
            if not NeedsComplianceChecks then begin
                ReplaceProductionCsid(EGSUnit, Token, Secret);
                exit;
            end;
            // A compliance CSID for the renewal. Keep it (the OTP is used up) and leave the production slot alone.
            EGSUnit."Compliance Request ID" := CopyStr(RequestId, 1, MaxStrLen(EGSUnit."Compliance Request ID"));
            EGSUnit.SetCertificate(false, DecodeToken(Token));
            EGSUnit.SetCsidSecret(false, Secret);
            EGSUnit."Renewal Pending" := true;
            EGSUnit.Modify();
            Commit();
        end;

        if not SendComplianceDocuments(Setup, EGSUnit, KeyVault, Summary, GatewayDown) then
            if GatewayDown then
                Error(GatewayDownErr, Summary.ToText())
            else
                Error(RenewalChecksFailedErr, EGSUnit.Code, Summary.ToText());

        Clear(ApiClient);
        ApiClient.RequestProductionCsid(Setup, EncodeToken(EGSUnit.GetCertificate(false)), EGSUnit.GetCsidSecret(false), EGSUnit."Compliance Request ID", RequestId, Token, Secret);
        ReplaceProductionCsid(EGSUnit, Token, Secret);
    end;

    local procedure ReplaceProductionCsid(var EGSUnit: Record "CIS ZATCA EGS Unit"; Token: Text; Secret: SecretText)
    begin
        StoreProductionCsid(EGSUnit, DecodeToken(Token), Secret);
        Message(RenewedMsg, EGSUnit.Code, EGSUnit."Certificate Expires On");
    end;

    /// <summary>
    /// Stores a production CSID that ZATCA has just issued, and checks it was stored. The certificate goes in
    /// first and is read back from the database; only then is the secret replaced. If the certificate did not
    /// stick, the error rolls back and the unit keeps its previous certificate and secret, which still match.
    /// (The EGS02 renewal of 23 Dec stored the new secret next to the old certificate: a CalcFields on the
    /// certificate between SetCertificate and Modify brought the old value back, and ZATCA answered 401.)
    /// </summary>
    procedure StoreProductionCsid(var EGSUnit: Record "CIS ZATCA EGS Unit"; CertificateBase64: Text; Secret: SecretText)
    var
        CertificateNotStoredErr: Label 'The new production certificate of EGS unit %1 could not be stored, so nothing was changed and the unit keeps its current CSID. Contact your partner before you request it again.', Comment = '%1 = EGS unit code';
    begin
        EGSUnit.UpdateCertificateExpiry(CertificateBase64);
        EGSUnit."Renewal Pending" := false;
        // Write the BLOB right before Modify: a CalcFields on it in between would bring back the stored value.
        EGSUnit.SetCertificate(true, CertificateBase64);
        EGSUnit.Modify();
        EGSUnit.Get(EGSUnit.Code);
        if EGSUnit.GetCertificate(true) <> CertificateBase64 then
            Error(CertificateNotStoredErr, EGSUnit.Code);
        EGSUnit.SetCsidSecret(true, Secret);
    end;

    /// <summary>Called by the compliance-check step once ZATCA accepts every required test document.</summary>
    procedure MarkComplianceChecked(var EGSUnit: Record "CIS ZATCA EGS Unit")
    begin
        CheckComplianceStatus(EGSUnit);
        if EGSUnit.Status = EGSUnit.Status::"Compliance Checked" then
            exit;
        EGSUnit.Status := EGSUnit.Status::"Compliance Checked";
        EGSUnit.Modify();
    end;

    /// <summary>
    /// Sends the sample documents ZATCA requires before it issues a production CSID: invoice, credit note
    /// and debit note for each invoice type the unit issues (standard, simplified), signed with the
    /// compliance CSID. The documents use their own ICV and PIH chain and do not touch the unit's chain.
    /// </summary>
    procedure RunComplianceChecks(var EGSUnit: Record "CIS ZATCA EGS Unit")
    var
        Setup: Record "CIS ZATCA Setup";
        KeyVault: Codeunit "CIS Key Vault Client";
        Readiness: Codeunit "CIS ZATCA Readiness";
        Summary: TextBuilder;
        Issues: List of [Text];
        AllPassed: Boolean;
        GatewayDown: Boolean;
    begin
        CheckComplianceStatus(EGSUnit);
        Readiness.GetSellerIssues(Issues);
        if Issues.Count() > 0 then
            if not Confirm(SellerIssuesQst, false, Readiness.JoinLines(Issues)) then
                exit;
        Setup.GetRecordOnce();
        InitKeyVault(Setup, KeyVault);
        AllPassed := SendComplianceDocuments(Setup, EGSUnit, KeyVault, Summary, GatewayDown);
        if GatewayDown then
            Error(GatewayDownErr, Summary.ToText());
        if not AllPassed then
            Error(ComplianceFailedErr, Summary.ToText());
        MarkComplianceChecked(EGSUnit);
        Message(CompliancePassedMsg, Summary.ToText());
    end;

    /// <summary>
    /// Sends the sample documents (invoice, credit note, debit note for each invoice type the unit issues)
    /// signed with the unit's compliance CSID. They use their own ICV and PIH chain. Returns true if all passed.
    /// </summary>
    local procedure SendComplianceDocuments(Setup: Record "CIS ZATCA Setup"; EGSUnit: Record "CIS ZATCA EGS Unit"; KeyVault: Codeunit "CIS Key Vault Client"; var Summary: TextBuilder; var GatewayDown: Boolean) AllPassed: Boolean
    var
        Pih: Text;
        Icv: Integer;
        TypeIndex: Integer;
        TypePosition: Integer;
    begin
        AllPassed := true;
        Pih := InitialPihTxt;
        // Invoice Types: first digit standard, second digit simplified.
        for TypePosition := 1 to 2 do
            if CopyStr(EGSUnit."Invoice Types", TypePosition, 1) = '1' then
                for TypeIndex := 1 to 3 do
                    if not GatewayDown then begin
                        if Icv > 0 then
                            Sleep(3000); // pace the calls: the gateway rate-limits bursts
                        Icv += 1;
                        if not SendComplianceDocument(Setup, EGSUnit, KeyVault, TypePosition = 2, TypeIndex, Icv, Pih, Summary, GatewayDown) then
                            AllPassed := false;
                    end;
        if GatewayDown then
            AllPassed := false;
    end;

    local procedure SendComplianceDocument(Setup: Record "CIS ZATCA Setup"; EGSUnit: Record "CIS ZATCA EGS Unit"; KeyVault: Codeunit "CIS Key Vault Client"; Simplified: Boolean; TypeIndex: Integer; Icv: Integer; var Pih: Text; var Summary: TextBuilder; var GatewayDown: Boolean): Boolean
    var
        ApiClient: Codeunit "CIS ZATCA API Client";
        Base64Convert: Codeunit "Base64 Convert";
        Response: JsonObject;
        Token: JsonToken;
        SignedXml: Text;
        InvoiceHash: Text;
        Uuid: Text;
        DocumentLabel: Text;
        ValidationStatus: Text;
        Messages: Text;
    begin
        BuildComplianceDocument(EGSUnit, KeyVault, Simplified, TypeIndex, Icv, Pih, SignedXml, InvoiceHash, Uuid, DocumentLabel);
        Pih := InvoiceHash;
        Response := ApiClient.ComplianceCheck(Setup, EncodeToken(EGSUnit.GetCertificate(false)), EGSUnit.GetCsidSecret(false), InvoiceHash,
            Uuid, Base64Convert.ToBase64(SignedXml));

        if Response.SelectToken('validationResults.status', Token) then
            if not Token.AsValue().IsNull() then
                ValidationStatus := Token.AsValue().AsText();
        if ValidationStatus = '' then
            Messages := CopyStr(ApiClient.GetLastResponseText(), 1, 500)
        else
            Messages := ValidationMessages(Response);
        Summary.AppendLine(StrSubstNo(ComplianceLineTxt, DocumentLabel, ApiClient.GetLastStatusCode(), ValidationStatus, Messages));
        GatewayDown := ApiClient.IsTransient(ApiClient.GetLastStatusCode());
        exit((ApiClient.GetLastStatusCode() in [200, 202]) and ((ValidationStatus = 'PASS') or (ValidationStatus = 'WARNING')));
    end;

    /// <summary>
    /// Diagnostic: downloads the request body the compliance check sends for the first document
    /// (standard invoice, or simplified if the unit issues only simplified), without credentials.
    /// Nothing is sent to ZATCA.
    /// </summary>
    procedure DownloadComplianceRequest(var EGSUnit: Record "CIS ZATCA EGS Unit")
    var
        Setup: Record "CIS ZATCA Setup";
        KeyVault: Codeunit "CIS Key Vault Client";
        Base64Convert: Codeunit "Base64 Convert";
        TempBlob: Codeunit "Temp Blob";
        Body: JsonObject;
        OutStr: OutStream;
        InStr: InStream;
        SignedXml: Text;
        InvoiceHash: Text;
        Uuid: Text;
        DocumentLabel: Text;
        BodyText: Text;
        FileName: Text;
    begin
        CheckComplianceStatus(EGSUnit);
        Setup.GetRecordOnce();
        InitKeyVault(Setup, KeyVault);
        BuildComplianceDocument(EGSUnit, KeyVault, CopyStr(EGSUnit."Invoice Types", 1, 1) <> '1', 1, 1, InitialPihTxt, SignedXml, InvoiceHash, Uuid, DocumentLabel);
        Body.Add('invoiceHash', InvoiceHash);
        Body.Add('uuid', Uuid);
        Body.Add('invoice', Base64Convert.ToBase64(SignedXml));
        Body.Add('certificate', EGSUnit.GetCertificate(false));
        Body.Add('baseUrl', Setup.GetBaseUrl());
        Body.WriteTo(BodyText);
        TempBlob.CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText(BodyText);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        FileName := 'zatca-compliance-request-' + EGSUnit.Code + '.json';
        DownloadFromStream(InStr, '', '', '', FileName);
    end;

    local procedure BuildComplianceDocument(EGSUnit: Record "CIS ZATCA EGS Unit"; KeyVault: Codeunit "CIS Key Vault Client"; Simplified: Boolean; TypeIndex: Integer; Icv: Integer; Pih: Text; var SignedXml: Text; var InvoiceHash: Text; var Uuid: Text; var DocumentLabel: Text)
    var
        TempHeader: Record "CIS ZATCA Doc. Header" temporary;
        TempLines: Record "CIS ZATCA Doc. Line" temporary;
        Mapping: Codeunit "CIS ZATCA Mapping";
        Signer: Codeunit "CIS ZATCA Signer";
    begin
        TempHeader.Init();
        TempHeader."Document No." := CopyStr('CMP-' + Format(Icv), 1, MaxStrLen(TempHeader."Document No."));
        TempHeader."Document UUID" := CreateGuid();
        TempHeader."Type Code" := CopyStr(SelectStr(TypeIndex, '388,381,383'), 1, 3);
        TempHeader.Simplified := Simplified;
        TempHeader."Issue Date" := Today();
        TempHeader."Issue Time" := DT2Time(CurrentDateTime());
        TempHeader."Currency Code" := 'SAR';
        TempHeader.ICV := Icv;
        TempHeader.PIH := CopyStr(Pih, 1, MaxStrLen(TempHeader.PIH));
        Mapping.SetSeller(TempHeader);
        if Simplified then
            TempHeader."Buyer Name" := 'Walk-in customer'
        else begin
            TempHeader."Buyer Name" := 'Compliance Test Buyer';
            TempHeader."Buyer VAT No." := BuyerVatTxt;
            TempHeader."Buyer Street" := 'Salah Al-Din';
            TempHeader."Buyer Building No." := '1111';
            TempHeader."Buyer District" := 'Al-Murooj';
            TempHeader."Buyer City" := 'Riyadh';
            TempHeader."Buyer Postal Code" := '12222';
            TempHeader."Buyer Country" := 'SA';
            TempHeader."Supply Date" := Today();
        end;
        if TypeIndex > 1 then begin
            TempHeader."Billing Reference No." := CopyStr('CMP-' + Format(Icv - TypeIndex + 1), 1, MaxStrLen(TempHeader."Billing Reference No."));
            TempHeader."Instruction Note" := 'Compliance check';
        end;
        TempHeader.Insert();

        TempLines.Init();
        TempLines."Line No." := 1;
        TempLines.Description := 'Compliance check item';
        TempLines.Quantity := 1;
        TempLines."Unit Price" := 100;
        TempLines."Line Amount" := 100;
        TempLines."VAT Category" := 'S';
        TempLines."VAT %" := 15;
        TempLines."VAT Amount" := 15;
        TempLines.Insert();

        SignedXml := Signer.SignInvoice(TempHeader, TempLines, EGSUnit.GetCertificate(false), EGSUnit."Key ID", KeyVault, InvoiceHash);
        Uuid := LowerCase(DelChr(Format(TempHeader."Document UUID"), '=', '{}'));
        DocumentLabel := TempHeader."Document No." + ' (' + TempHeader."Type Code" + SimplifiedSuffix(Simplified) + ')';
    end;

    local procedure ValidationMessages(Response: JsonObject): Text
    var
        Token: JsonToken;
        Item: JsonToken;
        Field: JsonToken;
        Result: TextBuilder;
        ListIndex: Integer;
    begin
        for ListIndex := 1 to 2 do
            if Response.SelectToken('validationResults.' + SelectStr(ListIndex, 'warningMessages,errorMessages'), Token) then
                if Token.IsArray() then
                    foreach Item in Token.AsArray() do
                        if Item.AsObject().Get('message', Field) then
                            Result.Append(' | ' + Field.AsValue().AsText());
        exit(Result.ToText());
    end;

    local procedure SimplifiedSuffix(Simplified: Boolean): Text
    begin
        if Simplified then
            exit(' simplified');
        exit(' standard');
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

    local procedure InitKeyVault(Setup: Record "CIS ZATCA Setup"; var KeyVault: Codeunit "CIS Key Vault Client")
    begin
        KeyVault.Initialize(Setup."Entra Tenant ID", Setup."Entra Client ID", Setup.GetClientSecret(), Setup."Key Vault URL");
    end;

    local procedure KeyName(EGSUnit: Record "CIS ZATCA EGS Unit"): Text
    begin
        // Key Vault names allow letters, digits and dashes.
        exit('zatca-' + LowerCase(DelChr(Format(EGSUnit.SystemId), '=', '{}')));
    end;

    local procedure CheckStatus(EGSUnit: Record "CIS ZATCA EGS Unit"; Expected: Enum "CIS ZATCA EGS Status")
    begin
        if EGSUnit.Status <> Expected then
            Error(WrongStatusErr, EGSUnit.Code, Expected, EGSUnit.Status);
    end;

    local procedure CheckComplianceStatus(EGSUnit: Record "CIS ZATCA EGS Unit")
    begin
        EGSUnit.CheckEnvironment();
        // The compliance checks can run again after they passed, until the production CSID is issued.
        if not (EGSUnit.Status in [EGSUnit.Status::"Compliance CSID", EGSUnit.Status::"Compliance Checked"]) then
            Error(WrongComplianceStatusErr, EGSUnit.Code, EGSUnit.Status::"Compliance CSID", EGSUnit.Status::"Compliance Checked", EGSUnit.Status);
    end;
}
