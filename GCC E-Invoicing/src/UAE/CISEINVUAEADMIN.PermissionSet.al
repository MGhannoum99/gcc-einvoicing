namespace CloudIT.EInvoicing.UAE;

permissionset 70827775 "CIS E-INV UAE ADMIN"
{
    Caption = 'GCC E-Invoicing UAE administration';
    Assignable = false;
    Permissions =
        tabledata "CIS UAE Setup" = RIMD,
        tabledata "CIS UAE Submission" = RIMD,
        table "CIS UAE Setup" = X,
        table "CIS UAE Submission" = X,
        table "CIS UAE Doc. Header" = X,
        table "CIS UAE Doc. Line" = X,
        table "CIS UAE Validation Issue" = X,
        page "CIS UAE Setup" = X,
        page "CIS UAE Submissions" = X,
        page "CIS UAE Validation Issues" = X,
        page "CIS UAE ASP Auth Code" = X,
        codeunit "CIS UAE Mapping" = X,
        codeunit "CIS UAE PINT Builder" = X,
        codeunit "CIS UAE Validator" = X,
        codeunit "CIS UAE Format" = X,
        codeunit "CIS UAE Integration" = X,
        codeunit "CIS UAE Loopback Adapter" = X,
        codeunit "CIS UAE Pagero Adapter" = X,
        codeunit "CIS UAE Readiness Check" = X;
}
