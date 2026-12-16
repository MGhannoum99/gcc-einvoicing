namespace CloudIT.EInvoicing.UAE;

permissionset 70827776 "CIS E-INV UAE USER"
{
    Caption = 'GCC E-Invoicing UAE posting user';
    Assignable = false;
    Permissions =
        tabledata "CIS UAE Setup" = R,
        tabledata "CIS UAE Submission" = RIM,
        table "CIS UAE Setup" = X,
        table "CIS UAE Submission" = X,
        table "CIS UAE Doc. Header" = X,
        table "CIS UAE Doc. Line" = X,
        table "CIS UAE Validation Issue" = X,
        page "CIS UAE Submissions" = X,
        page "CIS UAE Validation Issues" = X,
        codeunit "CIS UAE Mapping" = X,
        codeunit "CIS UAE PINT Builder" = X,
        codeunit "CIS UAE Validator" = X,
        codeunit "CIS UAE Format" = X,
        codeunit "CIS UAE Integration" = X,
        codeunit "CIS UAE Loopback Adapter" = X,
        codeunit "CIS UAE Pagero Adapter" = X,
        codeunit "CIS UAE Readiness Check" = X;
}
