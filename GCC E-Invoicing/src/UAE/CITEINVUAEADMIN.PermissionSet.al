namespace CloudIT.EInvoicing.UAE;

permissionset 70827775 "CIT E-INV UAE ADMIN"
{
    Caption = 'GCC E-Invoicing UAE administration';
    Assignable = false;
    Permissions =
        tabledata "CIT UAE Setup" = RIMD,
        tabledata "CIT UAE Submission" = RIMD,
        table "CIT UAE Setup" = X,
        table "CIT UAE Submission" = X,
        table "CIT UAE Doc. Header" = X,
        table "CIT UAE Doc. Line" = X,
        table "CIT UAE Validation Issue" = X,
        page "CIT UAE Setup" = X,
        page "CIT UAE Submissions" = X,
        page "CIT UAE Validation Issues" = X,
        page "CIT UAE ASP Auth Code" = X,
        codeunit "CIT UAE Mapping" = X,
        codeunit "CIT UAE PINT Builder" = X,
        codeunit "CIT UAE Validator" = X,
        codeunit "CIT UAE Format" = X,
        codeunit "CIT UAE Integration" = X,
        codeunit "CIT UAE Loopback Adapter" = X,
        codeunit "CIT UAE Pagero Adapter" = X,
        codeunit "CIT UAE Readiness Check" = X;
}
