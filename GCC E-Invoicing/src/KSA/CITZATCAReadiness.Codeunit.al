namespace CloudIT.EInvoicing.KSA;

using Microsoft.Foundation.Company;

/// <summary>
/// Master-data readiness check for the seller. ZATCA accepts invoices with these gaps but returns
/// warnings (BR-KSA-08 seller ID, BR-KSA-37 building number, BR-KSA-09 seller address).
/// </summary>
codeunit 70100019 "CIT ZATCA Readiness"
{
    Access = Public;

    var
        VatNoTxt: Label 'Company Information: VAT Registration No. must be 15 digits, starting and ending with 3.';
        CrNoTxt: Label 'Company Information: Registration No. (commercial registration, seller ID BT-29) is missing or has characters other than letters and digits.';
        BuildingNoTxt: Label 'Company Information: Building no. must be exactly 4 digits.';
        PostCodeTxt: Label 'Company Information: Post Code must be 5 digits.';
        MissingFieldTxt: Label 'Company Information: %1 is missing.', Comment = '%1 = field caption';
        ReadyMsg: Label 'The seller master data is ready for ZATCA.';
        IssuesMsg: Label 'ZATCA will accept invoices but return warnings until these are fixed:\%1', Comment = '%1 = list of issues';

    procedure GetSellerIssues(var Issues: List of [Text])
    var
        CompanyInformation: Record "Company Information";
    begin
        CompanyInformation.Get();
        if not IsZatcaVatNo(CompanyInformation."VAT Registration No.") then
            Issues.Add(VatNoTxt);
        if (CompanyInformation.CITZATCASellerCrNo() = '') or not IsAlphanumeric(CompanyInformation.CITZATCASellerCrNo()) then
            Issues.Add(CrNoTxt);
        if CompanyInformation.Address = '' then
            Issues.Add(StrSubstNo(MissingFieldTxt, CompanyInformation.FieldCaption(Address)));
        if not IsDigits(CompanyInformation."CIT ZATCA Building No.", 4) then
            Issues.Add(BuildingNoTxt);
        if CompanyInformation."CIT ZATCA District" = '' then
            Issues.Add(StrSubstNo(MissingFieldTxt, CompanyInformation.FieldCaption("CIT ZATCA District")));
        if CompanyInformation.City = '' then
            Issues.Add(StrSubstNo(MissingFieldTxt, CompanyInformation.FieldCaption(City)));
        if not IsDigits(CompanyInformation."Post Code", 5) then
            Issues.Add(PostCodeTxt);
    end;

    procedure ShowSellerReadiness()
    var
        Issues: List of [Text];
    begin
        GetSellerIssues(Issues);
        if Issues.Count() = 0 then
            Message(ReadyMsg)
        else
            Message(IssuesMsg, JoinLines(Issues));
    end;

    procedure JoinLines(Lines: List of [Text]): Text
    var
        Result: TextBuilder;
        Line: Text;
    begin
        foreach Line in Lines do
            Result.AppendLine('- ' + Line);
        exit(Result.ToText());
    end;

    /// <summary>A Saudi VAT number: 15 digits, starting and ending with 3.</summary>
    procedure IsZatcaVatNo(Value: Text): Boolean
    begin
        exit(IsDigits(Value, 15) and (CopyStr(Value, 1, 1) = '3') and (CopyStr(Value, 15, 1) = '3'));
    end;

    local procedure IsDigits(Value: Text; Length: Integer): Boolean
    begin
        exit((StrLen(Value) = Length) and (DelChr(Value, '=', '0123456789') = ''));
    end;

    local procedure IsAlphanumeric(Value: Text): Boolean
    begin
        exit(DelChr(UpperCase(Value), '=', 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789') = '');
    end;
}
