namespace CloudIT.EInvoicing.Test;

using CloudIT.EInvoicing.UAE;
using System.TestLibraries.Utilities;

/// <summary>
/// PINT AE builder and pre-send validation, on buffer data only. The same documents, built by
/// tools/reference/pint_ae_reference.py, pass the official PINT AE schematron.
/// </summary>
codeunit 70828170 "CIS UAE PINT Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";

    [Test]
    procedure CompleteInvoicePassesValidation()
    var
        TempHeader: Record "CIS UAE Doc. Header" temporary;
        TempLines: Record "CIS UAE Doc. Line" temporary;
        TempIssues: Record "CIS UAE Validation Issue" temporary;
        Validator: Codeunit "CIS UAE Validator";
    begin
        CreateStandardInvoice(TempHeader, TempLines);
        Assert.IsTrue(Validator.Validate(TempHeader, TempLines, TempIssues), Validator.Summary(TempIssues));
    end;

    [Test]
    procedure MissingFieldsAreAllReported()
    var
        TempHeader: Record "CIS UAE Doc. Header" temporary;
        TempLines: Record "CIS UAE Doc. Line" temporary;
        TempIssues: Record "CIS UAE Validation Issue" temporary;
        Validator: Codeunit "CIS UAE Validator";
    begin
        CreateStandardInvoice(TempHeader, TempLines);
        TempHeader."Seller TIN" := '123';
        TempHeader."Buyer Subdivision" := 'DUBAI';
        TempHeader."Due Date" := 0D;
        TempHeader.Modify();

        Assert.IsFalse(Validator.Validate(TempHeader, TempLines, TempIssues), 'Validation should fail.');
        Assert.AreEqual(3, TempIssues.Count(), 'Every finding is collected, not only the first.');
        TempIssues.SetRange("Field Reference", 'IBR-127-AE');
        Assert.RecordIsNotEmpty(TempIssues);
    end;

    [Test]
    procedure ExemptLineNeedsExemptionCode()
    var
        TempHeader: Record "CIS UAE Doc. Header" temporary;
        TempLines: Record "CIS UAE Doc. Line" temporary;
        TempIssues: Record "CIS UAE Validation Issue" temporary;
        Validator: Codeunit "CIS UAE Validator";
    begin
        CreateStandardInvoice(TempHeader, TempLines);
        AddLine(TempLines, 20000, 2, 250, 500, 0, 'E', 0);
        Validator.Validate(TempHeader, TempLines, TempIssues);
        TempIssues.SetRange("Field Reference", 'IBR-167-AE');
        Assert.RecordIsNotEmpty(TempIssues);
    end;

    [Test]
    procedure InvoiceXmlHasPintAeHeader()
    var
        TempHeader: Record "CIS UAE Doc. Header" temporary;
        TempLines: Record "CIS UAE Doc. Line" temporary;
        Builder: Codeunit "CIS UAE PINT Builder";
        Xml: Text;
    begin
        CreateStandardInvoice(TempHeader, TempLines);
        Xml := Builder.Build(TempHeader, TempLines);
        Assert.IsTrue(Xml.Contains('<cbc:CustomizationID>urn:peppol:pint:billing-1@ae-1</cbc:CustomizationID>'), 'CustomizationID');
        Assert.IsTrue(Xml.Contains('<cbc:ProfileExecutionID>00000000</cbc:ProfileExecutionID>'), 'Transaction type');
        Assert.IsTrue(Xml.Contains('<cbc:EndpointID schemeID="0235">1000000001</cbc:EndpointID>'), 'Seller endpoint');
        Assert.IsTrue(Xml.Contains('<cbc:CompanyID schemeAgencyID="TL" schemeAgencyName="Dubai DET">TL-123456</cbc:CompanyID>'), 'Seller legal registration');
        Assert.IsTrue(Xml.Contains('<cbc:PayableAmount currencyID="AED">945.00</cbc:PayableAmount>'), 'Payable amount');
    end;

    [Test]
    procedure DiscountBecomesLineAllowance()
    var
        TempHeader: Record "CIS UAE Doc. Header" temporary;
        TempLines: Record "CIS UAE Doc. Line" temporary;
        Builder: Codeunit "CIS UAE PINT Builder";
        Xml: Text;
    begin
        // 3 x 333.33 = 999.99 gross, 900.00 net: a 99.99 line allowance keeps ibr-147-ae true.
        CreateStandardInvoice(TempHeader, TempLines);
        Xml := Builder.Build(TempHeader, TempLines);
        Assert.IsTrue(Xml.Contains('<cbc:ChargeIndicator>false</cbc:ChargeIndicator><cbc:AllowanceChargeReasonCode>95</cbc:AllowanceChargeReasonCode><cbc:AllowanceChargeReason>Discount</cbc:AllowanceChargeReason><cbc:Amount currencyID="AED">99.99</cbc:Amount>'), 'Line allowance');
    end;

    [Test]
    procedure ForeignCurrencyAddsAedTotals()
    var
        TempHeader: Record "CIS UAE Doc. Header" temporary;
        TempLines: Record "CIS UAE Doc. Line" temporary;
        Builder: Codeunit "CIS UAE PINT Builder";
        Xml: Text;
    begin
        CreateStandardInvoice(TempHeader, TempLines);
        TempHeader."Currency Code" := 'USD';
        TempHeader."AED Rate" := 3.6725;
        TempHeader.Modify();
        Xml := Builder.Build(TempHeader, TempLines);
        Assert.IsTrue(Xml.Contains('<cbc:TaxCurrencyCode>AED</cbc:TaxCurrencyCode>'), 'Tax currency');
        Assert.IsTrue(Xml.Contains('<cbc:CalculationRate>3.6725</cbc:CalculationRate>'), 'Exchange rate');
        Assert.IsTrue(Xml.Contains('<cbc:DocumentDescription>AED 3470.51</cbc:DocumentDescription>'), 'AED total with VAT');
        Assert.IsTrue(Xml.Contains('<cbc:TaxAmount currencyID="AED">165.26</cbc:TaxAmount>'), 'AED VAT total');
    end;

    [Test]
    procedure ReverseChargeLineNeedsGoodsTypeAndGtin()
    var
        TempHeader: Record "CIS UAE Doc. Header" temporary;
        TempLines: Record "CIS UAE Doc. Line" temporary;
        TempIssues: Record "CIS UAE Validation Issue" temporary;
        Validator: Codeunit "CIS UAE Validator";
        Builder: Codeunit "CIS UAE PINT Builder";
        Xml: Text;
    begin
        CreateStandardInvoice(TempHeader, TempLines);
        AddLine(TempLines, 20000, 5, 2000, 10000, 0, 'AE', 5);
        Validator.Validate(TempHeader, TempLines, TempIssues);
        TempIssues.SetRange("Field Reference", 'IBR-166-AE');
        Assert.RecordIsNotEmpty(TempIssues);
        TempIssues.SetRange("Field Reference", 'IBR-174-AE');
        Assert.RecordIsNotEmpty(TempIssues);

        TempLines.Get(20000);
        TempLines."RCM Goods Type" := 'DL8.48.8.2';
        TempLines.GTIN := '04012345678901';
        TempLines.Modify();
        Assert.IsTrue(Validator.Validate(TempHeader, TempLines, TempIssues), Validator.Summary(TempIssues));
        Xml := Builder.Build(TempHeader, TempLines);
        Assert.IsTrue(Xml.Contains('<cbc:NatureCode>DL8.48.8.2</cbc:NatureCode>'), 'Reverse charge goods type');
        Assert.IsTrue(Xml.Contains('<cbc:ID schemeID="0160">04012345678901</cbc:ID>'), 'GTIN');
        Assert.IsTrue(Xml.Contains('<cbc:TaxableAmount currencyID="AED">10000.00</cbc:TaxableAmount><cbc:TaxAmount currencyID="AED">0.00</cbc:TaxAmount><cac:TaxCategory><cbc:ID>AE</cbc:ID><cbc:Percent>5</cbc:Percent>'), 'AE breakdown');
    end;

    [Test]
    procedure ReverseChargeNeedsBuyerTrn()
    var
        TempHeader: Record "CIS UAE Doc. Header" temporary;
        TempLines: Record "CIS UAE Doc. Line" temporary;
        TempIssues: Record "CIS UAE Validation Issue" temporary;
        Validator: Codeunit "CIS UAE Validator";
    begin
        CreateStandardInvoice(TempHeader, TempLines);
        TempHeader."Buyer TRN" := '';
        TempHeader.Modify();
        AddLine(TempLines, 20000, 5, 2000, 10000, 0, 'AE', 5);
        Validator.Validate(TempHeader, TempLines, TempIssues);
        TempIssues.SetRange("Field Reference", 'IBR-103-AE');
        Assert.RecordIsNotEmpty(TempIssues);
    end;

    [Test]
    procedure SpecialSupplyFlagsNeedTheirData()
    var
        TempHeader: Record "CIS UAE Doc. Header" temporary;
        TempLines: Record "CIS UAE Doc. Line" temporary;
        TempIssues: Record "CIS UAE Validation Issue" temporary;
        Validator: Codeunit "CIS UAE Validator";
        Builder: Codeunit "CIS UAE PINT Builder";
        Xml: Text;
    begin
        // Free trade zone + summary invoice + disclosed agent billing.
        CreateStandardInvoice(TempHeader, TempLines);
        TempHeader."Transaction Type" := '10010100';
        TempHeader.Modify();
        Validator.Validate(TempHeader, TempLines, TempIssues);
        Assert.AreEqual(3, TempIssues.Count(), Validator.Summary(TempIssues));
        TempIssues.SetRange("Field Reference", 'IBR-007-AE');
        Assert.RecordIsNotEmpty(TempIssues);
        TempIssues.SetRange("Field Reference", 'IBR-138-AE');
        Assert.RecordIsNotEmpty(TempIssues);
        TempIssues.SetRange("Field Reference", 'IBR-137-AE');
        Assert.RecordIsNotEmpty(TempIssues);

        TempHeader."Beneficiary ID" := '100000000300003';
        TempHeader."Period Start" := DMY2Date(1, 1, 2027);
        TempHeader."Period End" := DMY2Date(31, 1, 2027);
        TempHeader."Principal ID" := TempHeader."Seller TRN";
        TempHeader.Modify();
        Validator.Validate(TempHeader, TempLines, TempIssues);
        TempIssues.Reset();
        TempIssues.SetRange("Field Reference", 'IBR-176-AE');
        Assert.RecordIsNotEmpty(TempIssues);

        TempHeader."Principal ID" := '100000000400003';
        TempHeader.Modify();
        Assert.IsTrue(Validator.Validate(TempHeader, TempLines, TempIssues), Validator.Summary(TempIssues));
        Xml := Builder.Build(TempHeader, TempLines);
        Assert.IsTrue(Xml.Contains('<cac:InvoicePeriod><cbc:StartDate>2027-01-01</cbc:StartDate><cbc:EndDate>2027-01-31</cbc:EndDate></cac:InvoicePeriod>'), 'Invoice period');
        Assert.IsTrue(Xml.Contains('<cac:BuyerCustomerParty><cac:Party><cac:PartyIdentification><cbc:ID>100000000300003</cbc:ID>'), 'Beneficiary');
        Assert.IsTrue(Xml.Contains('<cac:SellerSupplierParty><cac:Party><cac:PartyIdentification><cbc:ID>100000000400003</cbc:ID>'), 'Principal');
    end;

    [Test]
    procedure DeemedSupplyNeedsNoPaymentTerms()
    var
        TempHeader: Record "CIS UAE Doc. Header" temporary;
        TempLines: Record "CIS UAE Doc. Line" temporary;
        TempIssues: Record "CIS UAE Validation Issue" temporary;
        Validator: Codeunit "CIS UAE Validator";
    begin
        CreateStandardInvoice(TempHeader, TempLines);
        TempHeader."Transaction Type" := '01000000';
        TempHeader."Due Date" := 0D;
        TempHeader."Payment Means Code" := '';
        TempHeader.Modify();
        Assert.IsTrue(Validator.Validate(TempHeader, TempLines, TempIssues), Validator.Summary(TempIssues));
    end;

    [Test]
    procedure EcommerceNeedsDeliveryAddress()
    var
        TempHeader: Record "CIS UAE Doc. Header" temporary;
        TempLines: Record "CIS UAE Doc. Line" temporary;
        TempIssues: Record "CIS UAE Validation Issue" temporary;
        Validator: Codeunit "CIS UAE Validator";
        Builder: Codeunit "CIS UAE PINT Builder";
    begin
        CreateStandardInvoice(TempHeader, TempLines);
        TempHeader."Transaction Type" := '00000010';
        TempHeader.Modify();
        Validator.Validate(TempHeader, TempLines, TempIssues);
        TempIssues.SetRange("Field Reference", 'IBR-142-AE');
        Assert.RecordIsNotEmpty(TempIssues);

        TempHeader."Delivery Street" := 'Corniche Road 5';
        TempHeader."Delivery City" := 'Abu Dhabi';
        TempHeader."Delivery Subdivision" := 'AUH';
        TempHeader."Delivery Country" := 'AE';
        TempHeader.Modify();
        Assert.IsTrue(Validator.Validate(TempHeader, TempLines, TempIssues), Validator.Summary(TempIssues));
        Assert.IsTrue(Builder.Build(TempHeader, TempLines).Contains('<cac:Delivery>'), 'Delivery address');
    end;

    [Test]
    procedure LocalCurrencyOtherThanAedIsAllowed()
    var
        TempHeader: Record "CIS UAE Doc. Header" temporary;
        TempLines: Record "CIS UAE Doc. Line" temporary;
        TempIssues: Record "CIS UAE Validation Issue" temporary;
        Validator: Codeunit "CIS UAE Validator";
    begin
        CreateStandardInvoice(TempHeader, TempLines);
        TempHeader."LCY Code" := 'USD';
        TempHeader."Currency Code" := 'USD';
        TempHeader."AED Rate" := 0;
        TempHeader.Modify();
        Validator.Validate(TempHeader, TempLines, TempIssues);
        TempIssues.SetRange("Field Reference", 'IBR-159-AE');
        Assert.RecordIsNotEmpty(TempIssues);

        TempHeader."AED Rate" := 3.6725;
        TempHeader.Modify();
        Assert.IsTrue(Validator.Validate(TempHeader, TempLines, TempIssues), Validator.Summary(TempIssues));
    end;

    [Test]
    procedure MarginSchemeNeedsCategoryNOnEveryLine()
    var
        TempHeader: Record "CIS UAE Doc. Header" temporary;
        TempLines: Record "CIS UAE Doc. Line" temporary;
        TempIssues: Record "CIS UAE Validation Issue" temporary;
        Validator: Codeunit "CIS UAE Validator";
        Builder: Codeunit "CIS UAE PINT Builder";
        Xml: Text;
    begin
        CreateStandardInvoice(TempHeader, TempLines);
        TempHeader."Transaction Type" := '00100000';
        TempHeader.Modify();
        Validator.Validate(TempHeader, TempLines, TempIssues);
        TempIssues.SetRange("Field Reference", 'IBR-116-AE');
        Assert.RecordIsNotEmpty(TempIssues);

        TempLines.Get(10000);
        TempLines."Tax Category" := 'N';
        TempLines."Unit Price" := 315;
        TempLines."Line Amount" := 945;
        TempLines."VAT Amount" := 0;
        TempLines.Modify();
        Assert.IsTrue(Validator.Validate(TempHeader, TempLines, TempIssues), Validator.Summary(TempIssues));
        Xml := Builder.Build(TempHeader, TempLines);
        Assert.IsTrue(Xml.Contains('<cbc:ProfileExecutionID>00100000</cbc:ProfileExecutionID>'), 'Margin flag');
        Assert.IsTrue(Xml.Contains('<cac:ClassifiedTaxCategory><cbc:ID>N</cbc:ID><cbc:Percent>5</cbc:Percent>'), 'Category N with rate');
        Assert.IsTrue(Xml.Contains('<cbc:PayableAmount currencyID="AED">945.00</cbc:PayableAmount>'), 'No VAT added on top');
    end;

    [Test]
    procedure CategoryNNeedsMarginFlag()
    var
        TempHeader: Record "CIS UAE Doc. Header" temporary;
        TempLines: Record "CIS UAE Doc. Line" temporary;
        TempIssues: Record "CIS UAE Validation Issue" temporary;
        Validator: Codeunit "CIS UAE Validator";
    begin
        CreateStandardInvoice(TempHeader, TempLines);
        TempLines.Get(10000);
        TempLines."Tax Category" := 'N';
        TempLines."VAT Amount" := 0;
        TempLines.Modify();
        Validator.Validate(TempHeader, TempLines, TempIssues);
        TempIssues.SetRange("Field Reference", 'IBR-116-AE');
        Assert.RecordIsNotEmpty(TempIssues);
    end;

    [Test]
    procedure CommercialInvoiceForExemptSuppliesNeedsBuyerLegalId()
    var
        TempHeader: Record "CIS UAE Doc. Header" temporary;
        TempLines: Record "CIS UAE Doc. Line" temporary;
        TempIssues: Record "CIS UAE Validation Issue" temporary;
        Validator: Codeunit "CIS UAE Validator";
        Builder: Codeunit "CIS UAE PINT Builder";
        Xml: Text;
    begin
        // Guidelines v2.1 18.3.1: only exempt or out-of-scope lines make a commercial invoice (480).
        CreateStandardInvoice(TempHeader, TempLines);
        TempLines.DeleteAll();
        AddLine(TempLines, 10000, 1, 900, 900, 0, 'E', 0);
        TempLines."Exemption Code" := 'DL8.46.1';
        TempLines."Exemption Reason" := 'Financial services';
        TempLines.Modify();
        TempHeader."Type Code" := '480';
        TempHeader."Buyer Legal Reg. ID" := '';
        TempHeader."Buyer Legal Reg. Type" := TempHeader."Buyer Legal Reg. Type"::" ";
        TempHeader."Buyer Legal Reg. Authority" := '';
        TempHeader.Modify();
        Validator.Validate(TempHeader, TempLines, TempIssues);
        TempIssues.SetRange("Field Reference", 'IBR-136-AE');
        Assert.RecordIsNotEmpty(TempIssues);
        TempIssues.SetRange("Field Reference", 'IBR-151-AE');
        Assert.RecordIsEmpty(TempIssues);

        TempHeader."Buyer Legal Reg. Type" := TempHeader."Buyer Legal Reg. Type"::TL;
        TempHeader."Buyer Legal Reg. ID" := 'CN-998877';
        TempHeader."Buyer Legal Reg. Authority" := 'Abu Dhabi ADDED';
        TempHeader.Modify();
        Assert.IsTrue(Validator.Validate(TempHeader, TempLines, TempIssues), Validator.Summary(TempIssues));
        Xml := Builder.Build(TempHeader, TempLines);
        Assert.IsTrue(Xml.Contains('<cbc:InvoiceTypeCode>480</cbc:InvoiceTypeCode>'), 'Commercial invoice type');
    end;

    [Test]
    procedure ParticipantBuyerNeedsNoLegalId()
    var
        TempHeader: Record "CIS UAE Doc. Header" temporary;
        TempLines: Record "CIS UAE Doc. Line" temporary;
        TempIssues: Record "CIS UAE Validation Issue" temporary;
        Validator: Codeunit "CIS UAE Validator";
    begin
        // PINT AE 1.0.5: a buyer whose electronic address is its TIN needs no legal ID on a tax invoice.
        CreateStandardInvoice(TempHeader, TempLines);
        TempHeader."Buyer Legal Reg. ID" := '';
        TempHeader."Buyer Legal Reg. Type" := TempHeader."Buyer Legal Reg. Type"::" ";
        TempHeader."Buyer Legal Reg. Authority" := '';
        TempHeader.Modify();
        Assert.IsTrue(Validator.Validate(TempHeader, TempLines, TempIssues), Validator.Summary(TempIssues));

        // A buyer that is not on the network yet needs its TRN (ibr-135-ae).
        TempHeader."Buyer Status" := TempHeader."Buyer Status"::"Not Onboarded";
        TempHeader."Buyer Endpoint" := '9900000098';
        TempHeader."Buyer TRN" := '';
        TempHeader.Modify();
        Validator.Validate(TempHeader, TempLines, TempIssues);
        TempIssues.SetRange("Field Reference", 'IBR-135-AE');
        Assert.RecordIsNotEmpty(TempIssues);
    end;

    local procedure CreateStandardInvoice(var TempHeader: Record "CIS UAE Doc. Header" temporary; var TempLines: Record "CIS UAE Doc. Line" temporary)
    begin
        TempHeader.Init();
        TempHeader."Document No." := 'SI-0001';
        TempHeader."Document UUID" := CreateGuid();
        TempHeader."Type Code" := '380';
        TempHeader."Issue Date" := DMY2Date(15, 1, 2027);
        TempHeader."Due Date" := DMY2Date(14, 2, 2027);
        TempHeader."Transaction Type" := '00000000';
        TempHeader."Currency Code" := 'AED';
        TempHeader."LCY Code" := 'AED';
        TempHeader."AED Rate" := 1;
        TempHeader."Payment Means Code" := '30';
        TempHeader."Payee IBAN" := 'AE070331234567890123456';
        TempHeader."Seller Name" := 'Cloud IT Test Seller LLC';
        TempHeader."Seller TIN" := '1000000001';
        TempHeader."Seller TRN" := '100000000100003';
        TempHeader."Seller Legal Reg. Type" := TempHeader."Seller Legal Reg. Type"::TL;
        TempHeader."Seller Legal Reg. ID" := 'TL-123456';
        TempHeader."Seller Legal Reg. Authority" := 'Dubai DET';
        TempHeader."Seller Street" := 'Sheikh Zayed Road 1';
        TempHeader."Seller City" := 'Dubai';
        TempHeader."Seller Subdivision" := 'DXB';
        TempHeader."Seller Country" := 'AE';
        TempHeader."Buyer Name" := 'Test Buyer LLC';
        TempHeader."Buyer Status" := TempHeader."Buyer Status"::Participant;
        TempHeader."Buyer Endpoint" := '1000000002';
        TempHeader."Buyer TRN" := '100000000200003';
        TempHeader."Buyer Legal Reg. Type" := TempHeader."Buyer Legal Reg. Type"::TL;
        TempHeader."Buyer Legal Reg. ID" := 'CN-998877';
        TempHeader."Buyer Legal Reg. Authority" := 'Abu Dhabi ADDED';
        TempHeader."Buyer Street" := 'Corniche Road 5';
        TempHeader."Buyer City" := 'Abu Dhabi';
        TempHeader."Buyer Subdivision" := 'AUH';
        TempHeader."Buyer Country" := 'AE';
        TempHeader.Insert();
        AddLine(TempLines, 10000, 3, 333.33, 900, 45, 'S', 5);
    end;

    local procedure AddLine(var TempLines: Record "CIS UAE Doc. Line" temporary; LineNo: Integer; Quantity: Decimal; UnitPrice: Decimal; LineAmount: Decimal; VatAmount: Decimal; Category: Code[2]; VatPercent: Decimal)
    begin
        TempLines.Init();
        TempLines."Line No." := LineNo;
        TempLines.Name := 'Laptop stand';
        TempLines.Description := 'Aluminium laptop stand';
        TempLines.Quantity := Quantity;
        TempLines."Unit Code" := 'H87';
        TempLines."Unit Price" := UnitPrice;
        TempLines."Line Amount" := LineAmount;
        TempLines."VAT Amount" := VatAmount;
        TempLines."Tax Category" := Category;
        TempLines."VAT %" := VatPercent;
        TempLines."VAT Setup Key" := 'TEST / TEST';
        TempLines.Insert();
    end;
}
