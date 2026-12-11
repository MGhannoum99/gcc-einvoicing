namespace CloudIT.EInvoicing.KSA;

using Microsoft.Foundation.Company;

tableextension 70100000 "CIT ZATCA Company Info." extends "Company Information"
{
    fields
    {
        field(70100000; "CIT ZATCA CR No."; Text[20]) { Caption = 'Branch CR no. (if different)'; DataClassification = CustomerContent; }
        field(70100001; "CIT ZATCA Building No."; Text[10]) { Caption = 'Building no.'; DataClassification = CustomerContent; }
        field(70100002; "CIT ZATCA Additional No."; Text[10]) { Caption = 'Additional no.'; DataClassification = CustomerContent; }
        field(70100003; "CIT ZATCA District"; Text[100]) { Caption = 'District'; DataClassification = CustomerContent; }
    }

    /// <summary>Seller ID (BT-29, scheme CRN): the branch CR when set, otherwise the base Registration No.</summary>
    procedure CITZATCASellerCrNo(): Text
    begin
        if "CIT ZATCA CR No." <> '' then
            exit("CIT ZATCA CR No.");
        exit("Registration No.");
    end;
}
