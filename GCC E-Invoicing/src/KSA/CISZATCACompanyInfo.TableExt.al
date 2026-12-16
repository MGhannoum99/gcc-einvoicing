namespace CloudIT.EInvoicing.KSA;

using Microsoft.Foundation.Company;

tableextension 70827575 "CIS ZATCA Company Info." extends "Company Information"
{
    fields
    {
        field(70827575; "CIS ZATCA CR No."; Text[20]) { Caption = 'Branch CR no. (if different)'; DataClassification = CustomerContent; }
        field(70827576; "CIS ZATCA Building No."; Text[10]) { Caption = 'Building no.'; DataClassification = CustomerContent; }
        field(70827577; "CIS ZATCA Additional No."; Text[10]) { Caption = 'Additional no.'; DataClassification = CustomerContent; }
        field(70827578; "CIS ZATCA District"; Text[100]) { Caption = 'District'; DataClassification = CustomerContent; }
    }

    /// <summary>Seller ID (BT-29, scheme CRN): the branch CR when set, otherwise the base Registration No.</summary>
    procedure CISZATCASellerCrNo(): Text
    begin
        if "CIS ZATCA CR No." <> '' then
            exit("CIS ZATCA CR No.");
        exit("Registration No.");
    end;
}
