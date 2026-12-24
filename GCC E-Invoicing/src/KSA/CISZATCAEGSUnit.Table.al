namespace CloudIT.EInvoicing.KSA;

using CloudIT.EInvoicing.Core;

/// <summary>
/// One e-invoice generation solution (EGS) unit registered with ZATCA. Holds the key
/// reference, the CSIDs and the hash chain state (invoice counter and previous invoice hash).
/// </summary>
table 70827576 "CIS ZATCA EGS Unit"
{
    Caption = 'ZATCA EGS Unit';
    DataClassification = CustomerContent;
    LookupPageId = "CIS ZATCA EGS Units";
    DrillDownPageId = "CIS ZATCA EGS Units";

    fields
    {
        field(1; "Code"; Code[20])
        {
            Caption = 'Code';
            NotBlank = true;
        }
        field(2; Description; Text[100])
        {
            Caption = 'Description';
        }
        field(10; "Serial Number"; Text[100])
        {
            Caption = 'EGS serial number';
            ToolTip = 'Format 1-<solution name>|2-<model or version>|3-<serial>, for example 1-CIS|2-BC|3-<unique id>.';
        }
        field(11; "Organization Unit"; Text[100])
        {
            Caption = 'Organization unit (branch name, or the 10-digit TIN for VAT groups)';
        }
        field(12; "Invoice Types"; Code[4])
        {
            Caption = 'Invoice types';
            InitValue = '1100';
            ToolTip = 'Four digits: standard, simplified, then two reserved digits. 1100 = standard and simplified.';
        }
        field(13; Location; Text[100])
        {
            Caption = 'Location (registered address)';
        }
        field(20; "Key ID"; Text[250])
        {
            Caption = 'Key Vault key ID';
            Editable = false;
        }
        field(21; Status; Enum "CIS ZATCA EGS Status")
        {
            Caption = 'Status';
            Editable = false;
        }
        field(22; Environment; Enum "CIS ZATCA Environment")
        {
            Caption = 'Onboarded in';
            Editable = false;
        }
        field(23; "Renewal Pending"; Boolean)
        {
            Caption = 'Renewal in progress';
            Editable = false;
        }
        field(30; "Compliance Request ID"; Text[50])
        {
            Caption = 'Compliance request ID';
            Editable = false;
        }
        field(31; "Compliance Certificate"; Blob)
        {
            Caption = 'Compliance CSID certificate';
        }
        field(32; "Production Certificate"; Blob)
        {
            Caption = 'Production CSID certificate';
        }
        field(33; "Certificate Expires On"; DateTime)
        {
            Caption = 'Certificate expires on';
            Editable = false;
        }
        field(34; "Certificate Serial No."; Text[100])
        {
            Caption = 'Certificate serial no.';
            Editable = false;
        }
        field(35; "Certificate Issued On"; DateTime)
        {
            Caption = 'Certificate issued on';
            Editable = false;
        }
        field(40; "Last ICV"; BigInteger)
        {
            Caption = 'Last invoice counter value';
            Editable = false;
        }
        field(41; "Last Invoice Hash"; Text[100])
        {
            Caption = 'Last invoice hash';
            Editable = false;
        }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    var
        // Initial previous-invoice hash defined by ZATCA: Base64 of the hex text of SHA-256("0").
        InitialInvoiceHashTxt: Label 'NWZlY2ViNjZmZmM4NmYzOGQ5NTI3ODZjNmQ2OTZjNzljMmRiYzIzOWRkNGU5MWI0NjcyOWQ3M2EyN2ZiNTdlOQ==', Locked = true;

    trigger OnInsert()
    begin
        if "Last Invoice Hash" = '' then
            "Last Invoice Hash" := InitialInvoiceHashTxt;
    end;

    local procedure SecretKey(Kind: Text): Text
    begin
        exit('CIS-ZATCA-' + Kind + '-' + Format(SystemId));
    end;

    procedure SetCsidSecret(Production: Boolean; Secret: SecretText)
    begin
        if Production then
            IsolatedStorage.Set(SecretKey('ProdSecret'), Secret, DataScope::Company)
        else
            IsolatedStorage.Set(SecretKey('ComplSecret'), Secret, DataScope::Company);
    end;

    procedure GetCsidSecret(Production: Boolean) Secret: SecretText
    begin
        if Production then begin
            if IsolatedStorage.Get(SecretKey('ProdSecret'), DataScope::Company, Secret) then;
        end else
            if IsolatedStorage.Get(SecretKey('ComplSecret'), DataScope::Company, Secret) then;
    end;

    /// <summary>Certificate as Base64 DER (ZATCA's binarySecurityToken, decoded once).</summary>
    procedure GetCertificate(Production: Boolean): Text
    var
        InStr: InStream;
        Value: Text;
    begin
        if Production then begin
            CalcFields("Production Certificate");
            "Production Certificate".CreateInStream(InStr, TextEncoding::UTF8);
        end else begin
            CalcFields("Compliance Certificate");
            "Compliance Certificate".CreateInStream(InStr, TextEncoding::UTF8);
        end;
        InStr.Read(Value);
        exit(Value);
    end;

    procedure SetCertificate(Production: Boolean; CertificateBase64: Text)
    var
        OutStr: OutStream;
    begin
        if Production then
            "Production Certificate".CreateOutStream(OutStr, TextEncoding::UTF8)
        else
            "Compliance Certificate".CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.Write(CertificateBase64);
    end;

    /// <summary>Sets Certificate Issued On, Expires On and the serial number from the stored production certificate.</summary>
    procedure UpdateCertificateExpiry()
    begin
        UpdateCertificateExpiry(GetCertificate(true));
    end;

    /// <summary>
    /// Sets Certificate Issued On, Expires On and the serial number from the given production certificate. Callers that
    /// have just called SetCertificate pass the new certificate here: reading it back with GetCertificate runs
    /// CalcFields, which can return the value still stored in the database instead of the one not yet modified.
    /// </summary>
    procedure UpdateCertificateExpiry(CertificateBase64: Text)
    var
        X509: Codeunit "CIS X509 Reader";
    begin
        if CertificateBase64 = '' then
            exit;
        X509.LoadFromBase64(CertificateBase64);
        "Certificate Expires On" := X509.ValidTo();
        "Certificate Issued On" := X509.ValidFrom();
        "Certificate Serial No." := CopyStr(X509.SerialNumberDecimal(), 1, MaxStrLen("Certificate Serial No."));
    end;

    /// <summary>True when the production certificate's end date has passed.</summary>
    procedure IsCertificateExpired(): Boolean
    begin
        exit(("Certificate Expires On" <> 0DT) and ("Certificate Expires On" < CurrentDateTime()));
    end;

    /// <summary>
    /// Sets an active unit whose production certificate has passed its end date to Expired, so it can be
    /// onboarded again. ZATCA only renews a CSID that is still valid. Returns true when the status changed.
    /// </summary>
    procedure MarkExpiredIfNeeded(): Boolean
    begin
        if (Status <> Status::Active) or not IsCertificateExpired() then
            exit(false);
        Status := Status::Expired;
        Modify();
        exit(true);
    end;

    /// <summary>Certificates only work in the Fatoora environment that issued them.</summary>
    procedure CheckEnvironment()
    var
        Setup: Record "CIS ZATCA Setup";
        WrongEnvironmentErr: Label 'EGS unit %1 was onboarded in the %2 environment, but ZATCA Setup now uses %3. Onboard a new EGS unit for %3 and make it the default, or switch ZATCA Setup back to %2.', Comment = '%1 = EGS unit code, %2 = environment of the unit, %3 = environment in ZATCA Setup';
        NotOnboardedErr: Label 'EGS unit %1 is not onboarded yet (status: %2). Run Create signing key and Request compliance CSID first.', Comment = '%1 = EGS unit code, %2 = status';
    begin
        // Onboarded in is only set with the compliance CSID; before that it shows the enum default.
        if Status in [Status::New, Status::"Key Created"] then
            Error(NotOnboardedErr, Code, Status);
        Setup.GetRecordOnce();
        if Environment <> Setup.Environment then
            Error(WrongEnvironmentErr, Code, Environment, Setup.Environment);
    end;
}
