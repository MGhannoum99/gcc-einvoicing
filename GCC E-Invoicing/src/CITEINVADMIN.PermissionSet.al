namespace CloudIT.EInvoicing;

using CloudIT.EInvoicing.KSA;
using CloudIT.EInvoicing.Core;
using CloudIT.EInvoicing.UAE;

permissionset 70100000 "CIT E-INV ADMIN"
{
    Caption = 'GCC E-Invoicing administration';
    Assignable = true;
    IncludedPermissionSets = "CIT E-INV UAE ADMIN";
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
        page "CIT ZATCA OTP Dialog" = X,
        page "CIT ZATCA Submissions" = X,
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
        codeunit "CIT ZATCA Onboarding" = X,
        codeunit "CIT ZATCA Readiness" = X,
        codeunit "CIT ZATCA Sales Subscribers" = X,
        codeunit "CIT ZATCA Print" = X,
        report "CIT ZATCA Sales Invoice" = X,
        report "CIT ZATCA Sales Credit Memo" = X,
        codeunit "CIT ZATCA Upgrade" = X;
}
