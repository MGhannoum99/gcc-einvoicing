namespace CloudIT.EInvoicing;

using CloudIT.EInvoicing.KSA;
using CloudIT.EInvoicing.Core;
using CloudIT.EInvoicing.UAE;

permissionset 70100001 "CIT E-INV USER"
{
    Caption = 'GCC E-Invoicing posting user';
    Assignable = true;
    IncludedPermissionSets = "CIT E-INV UAE USER";
    Permissions =
        tabledata "CIT ZATCA Setup" = R,
        tabledata "CIT ZATCA EGS Unit" = RM,
        tabledata "CIT ZATCA Submission" = RIM,
        table "CIT ZATCA Doc. Header" = X,
        table "CIT ZATCA Doc. Line" = X,
        page "CIT ZATCA Submissions" = X,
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
        codeunit "CIT ZATCA Integration" = X,
        codeunit "CIT ZATCA Onboarding" = X,
        codeunit "CIT ZATCA Readiness" = X,
        codeunit "CIT ZATCA Sales Subscribers" = X,
        codeunit "CIT ZATCA Print" = X,
        report "CIT ZATCA Sales Invoice" = X,
        report "CIT ZATCA Sales Credit Memo" = X;
}
