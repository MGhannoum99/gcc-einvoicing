namespace CloudIT.EInvoicing;

using CloudIT.EInvoicing.KSA;
using CloudIT.EInvoicing.Core;
using CloudIT.EInvoicing.UAE;

permissionset 70827575 "CIS E-INV ADMIN"
{
    Caption = 'GCC E-Invoicing administration';
    Assignable = true;
    IncludedPermissionSets = "CIS E-INV UAE ADMIN";
    Permissions =
        tabledata "CIS ZATCA Setup" = RIMD,
        tabledata "CIS ZATCA EGS Unit" = RIMD,
        tabledata "CIS ZATCA Submission" = RIMD,
        table "CIS ZATCA Setup" = X,
        table "CIS ZATCA EGS Unit" = X,
        table "CIS ZATCA Submission" = X,
        table "CIS ZATCA Doc. Header" = X,
        table "CIS ZATCA Doc. Line" = X,
        page "CIS ZATCA Setup" = X,
        page "CIS ZATCA EGS Units" = X,
        page "CIS ZATCA OTP Dialog" = X,
        page "CIS ZATCA Submissions" = X,
        codeunit "CIS Bytes" = X,
        codeunit "CIS DER" = X,
        codeunit "CIS X509 Reader" = X,
        codeunit "CIS Canonical Xml Writer" = X,
        codeunit "CIS Key Vault Client" = X,
        codeunit "CIS ZATCA QR" = X,
        codeunit "CIS ZATCA CSR" = X,
        codeunit "CIS ZATCA API Client" = X,
        codeunit "CIS ZATCA UBL Builder" = X,
        codeunit "CIS ZATCA Signer" = X,
        codeunit "CIS ZATCA Mapping" = X,
        codeunit "CIS ZATCA Format" = X,
        codeunit "CIS ZATCA VAT Exemptions" = X,
        codeunit "CIS ZATCA Integration" = X,
        codeunit "CIS ZATCA Onboarding" = X,
        codeunit "CIS ZATCA Readiness" = X,
        codeunit "CIS ZATCA Sales Subscribers" = X,
        codeunit "CIS ZATCA Print" = X,
        report "CIS ZATCA Sales Invoice" = X,
        report "CIS ZATCA Sales Credit Memo" = X,
        codeunit "CIS ZATCA Upgrade" = X;
}
