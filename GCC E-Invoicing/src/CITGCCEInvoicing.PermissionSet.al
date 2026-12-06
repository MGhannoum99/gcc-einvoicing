namespace CloudIT.EInvoicing;

using CloudIT.EInvoicing.KSA;
using CloudIT.EInvoicing.Core;

permissionset 70100000 "CIT E-INV ADMIN"
{
    Caption = 'GCC E-Invoicing administration';
    Assignable = true;
    Permissions =
        tabledata "CIT ZATCA Setup" = RIMD,
        tabledata "CIT ZATCA EGS Unit" = RIMD,
        tabledata "CIT ZATCA Submission" = RIMD,
        table "CIT ZATCA Setup" = X,
        table "CIT ZATCA EGS Unit" = X,
        table "CIT ZATCA Submission" = X,
        table "CIT ZATCA Doc. Header" = X,
        table "CIT ZATCA Doc. Line" = X,
        page "CIT ZATCA Setup" = X,
        page "CIT ZATCA EGS Units" = X,
        codeunit "CIT Bytes" = X,
        codeunit "CIT DER" = X,
        codeunit "CIT X509 Reader" = X,
        codeunit "CIT Canonical Xml Writer" = X,
        codeunit "CIT Key Vault Client" = X,
        codeunit "CIT ZATCA QR" = X,
        codeunit "CIT ZATCA CSR" = X,
        codeunit "CIT ZATCA API Client" = X,
        codeunit "CIT ZATCA UBL Builder" = X,
        codeunit "CIT ZATCA Signer" = X,
        codeunit "CIT ZATCA Mapping" = X,
        codeunit "CIT ZATCA Format" = X,
        codeunit "CIT ZATCA Integration" = X,
        codeunit "CIT ZATCA Onboarding" = X;
}

permissionset 70100001 "CIT E-INV USER"
{
    Caption = 'GCC E-Invoicing posting user';
    Assignable = true;
    Permissions =
        tabledata "CIT ZATCA Setup" = R,
        tabledata "CIT ZATCA EGS Unit" = RM,
        tabledata "CIT ZATCA Submission" = RIM,
        table "CIT ZATCA Doc. Header" = X,
        table "CIT ZATCA Doc. Line" = X,
        codeunit "CIT Bytes" = X,
        codeunit "CIT DER" = X,
        codeunit "CIT X509 Reader" = X,
        codeunit "CIT Canonical Xml Writer" = X,
        codeunit "CIT Key Vault Client" = X,
        codeunit "CIT ZATCA QR" = X,
        codeunit "CIT ZATCA API Client" = X,
        codeunit "CIT ZATCA UBL Builder" = X,
        codeunit "CIT ZATCA Signer" = X,
        codeunit "CIT ZATCA Mapping" = X,
        codeunit "CIT ZATCA Format" = X,
        codeunit "CIT ZATCA Integration" = X;
}
