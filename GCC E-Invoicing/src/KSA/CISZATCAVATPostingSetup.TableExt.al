namespace CloudIT.EInvoicing.KSA;

using Microsoft.Finance.VAT.Setup;

tableextension 70827577 "CIS ZATCA VAT Posting Setup" extends "VAT Posting Setup"
{
    fields
    {
        field(70827575; "CIS ZATCA VAT Category"; Code[2])
        {
            Caption = 'ZATCA VAT category';
            ToolTip = 'S = standard rate, Z = zero rated, E = exempt, O = out of scope.';
            DataClassification = CustomerContent;

            trigger OnValidate()
            var
                VATExemptions: Codeunit "CIS ZATCA VAT Exemptions";
                InvalidCategoryErr: Label 'The ZATCA VAT category must be S, Z, E or O.';
            begin
                if not ("CIS ZATCA VAT Category" in ['', 'S', 'Z', 'E', 'O']) then
                    Error(InvalidCategoryErr);
                // Standard-rated lines carry no exemption; a code from another category no longer fits.
                if ("CIS ZATCA VAT Category" in ['', 'S']) or
                   (("CIS ZATCA Exemption Code" <> '') and (VATExemptions.CategoryOf("CIS ZATCA Exemption Code") <> "CIS ZATCA VAT Category"))
                then begin
                    "CIS ZATCA Exemption Code" := '';
                    "CIS ZATCA Exemption Reason" := '';
                end;
            end;
        }
        field(70827576; "CIS ZATCA Exemption Code"; Code[20])
        {
            Caption = 'ZATCA exemption reason code';
            ToolTip = 'VATEX-SA code, required for categories Z, E and O.';
            DataClassification = CustomerContent;

            trigger OnValidate()
            var
                VATExemptions: Codeunit "CIS ZATCA VAT Exemptions";
                Category: Code[2];
                UnknownCodeErr: Label '%1 is not a ZATCA exemption reason code. Use one of: E: %2. Z: %3. O: %4.', Comment = '%1 = entered code, %2/%3/%4 = codes for categories E, Z and O';
                WrongCategoryErr: Label '%1 belongs to ZATCA VAT category %2, but this setup has category %3. Use one of: %4.', Comment = '%1 = exemption code, %2 = category of the code, %3 = category on the setup, %4 = codes for the setup category';
            begin
                if "CIS ZATCA Exemption Code" = '' then begin
                    "CIS ZATCA Exemption Reason" := '';
                    exit;
                end;
                Category := VATExemptions.CategoryOf("CIS ZATCA Exemption Code");
                if Category = '' then
                    Error(UnknownCodeErr, "CIS ZATCA Exemption Code", VATExemptions.CodesFor('E'), VATExemptions.CodesFor('Z'), VATExemptions.CodesFor('O'));
                if "CIS ZATCA VAT Category" in ['', 'S'] then
                    "CIS ZATCA VAT Category" := Category
                else
                    if Category <> "CIS ZATCA VAT Category" then
                        Error(WrongCategoryErr, "CIS ZATCA Exemption Code", Category, "CIS ZATCA VAT Category", VATExemptions.CodesFor("CIS ZATCA VAT Category"));
                // ZATCA requires the code's standard text (BR-KSA-83); only VATEX-SA-OOS takes the taxpayer's own reason.
                if not VATExemptions.HasFreeText("CIS ZATCA Exemption Code") then
                    "CIS ZATCA Exemption Reason" := VATExemptions.StandardTextOf("CIS ZATCA Exemption Code");
            end;
        }
        field(70827577; "CIS ZATCA Exemption Reason"; Text[250])
        {
            Caption = 'ZATCA exemption reason';
            DataClassification = CustomerContent;

            trigger OnValidate()
            var
                VATExemptions: Codeunit "CIS ZATCA VAT Exemptions";
                FixedTextErr: Label 'The reason for %1 must be ZATCA''s standard text: %2', Comment = '%1 = exemption code, %2 = standard text';
            begin
                if ("CIS ZATCA Exemption Code" <> '') and not VATExemptions.HasFreeText("CIS ZATCA Exemption Code") then
                    if "CIS ZATCA Exemption Reason" <> VATExemptions.StandardTextOf("CIS ZATCA Exemption Code") then
                        Error(FixedTextErr, "CIS ZATCA Exemption Code", VATExemptions.StandardTextOf("CIS ZATCA Exemption Code"));
            end;
        }
    }
}
