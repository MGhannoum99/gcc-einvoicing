namespace CloudIT.EInvoicing.KSA;

using Microsoft.Sales.Customer;

tableextension 70827576 "CIS ZATCA Customer" extends Customer
{
    fields
    {
        field(70827575; "CIS ZATCA Building No."; Text[10]) { Caption = 'Building no.'; DataClassification = CustomerContent; }
        field(70827576; "CIS ZATCA Additional No."; Text[10]) { Caption = 'Additional no.'; DataClassification = CustomerContent; }
        field(70827577; "CIS ZATCA District"; Text[100]) { Caption = 'District'; DataClassification = CustomerContent; }
        field(70827578; "CIS ZATCA Buyer ID Scheme"; Code[10])
        {
            Caption = 'Buyer ID scheme';
            ToolTip = 'TIN, CRN, MOM, MLS, 700, SAG, NAT, GCC, IQA, PAS or OTH. Needed when the buyer has no VAT number.';
            DataClassification = CustomerContent;
        }
        field(70827579; "CIS ZATCA Buyer ID"; Text[50]) { Caption = 'Buyer ID'; DataClassification = CustomerContent; }
        field(70827580; "CIS ZATCA Simplified"; Boolean)
        {
            Caption = 'Simplified invoices (B2C)';
            ToolTip = 'Specifies that invoices to this customer are simplified tax invoices, reported to ZATCA instead of cleared.';
            DataClassification = CustomerContent;
        }
    }
}
