namespace CloudIT.EInvoicing.UAE;

using CloudIT.EInvoicing.Core;

/// <summary>
/// Writes PINT AE (urn:peppol:pint:billing-1@ae-1) UBL 2.1 invoices and credit notes from the
/// buffer. Element order follows the UBL 2.1 schema. tools/reference/pint_ae_reference.py mirrors
/// this codeunit and its output passes the official PINT AE schematron; change both together.
/// </summary>
codeunit 70100201 "CIT UAE PINT Builder"
{
    Access = Public;

    var
        Writer: Codeunit "CIT Canonical Xml Writer";
        InvoiceNsTxt: Label 'urn:oasis:names:specification:ubl:schema:xsd:Invoice-2', Locked = true;
        CreditNoteNsTxt: Label 'urn:oasis:names:specification:ubl:schema:xsd:CreditNote-2', Locked = true;
        CacNsTxt: Label 'urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2', Locked = true;
        CbcNsTxt: Label 'urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2', Locked = true;
        CustomizationIdTxt: Label 'urn:peppol:pint:billing-1@ae-1', Locked = true;
        ProfileIdTxt: Label 'urn:peppol:bis:billing', Locked = true;
        UaeSchemeTxt: Label '0235', Locked = true;
        AedTxt: Label 'AED', Locked = true;
        VatTxt: Label 'VAT', Locked = true;

    procedure Build(var Header: Record "CIT UAE Doc. Header"; var Lines: Record "CIT UAE Doc. Line"): Text
    var
        Credit: Boolean;
    begin
        Credit := Header.IsCreditNote();
        Writer.Reset();
        if Credit then begin
            Writer.StartElement('CreditNote');
            Writer.AddNamespace('', CreditNoteNsTxt);
        end else begin
            Writer.StartElement('Invoice');
            Writer.AddNamespace('', InvoiceNsTxt);
        end;
        Writer.AddNamespace('cac', CacNsTxt);
        Writer.AddNamespace('cbc', CbcNsTxt);

        Writer.Element('cbc:CustomizationID', CustomizationIdTxt);
        Writer.Element('cbc:ProfileID', ProfileIdTxt);
        Writer.Element('cbc:ProfileExecutionID', Header."Transaction Type");
        Writer.Element('cbc:ID', Header."Document No.");
        Writer.Element('cbc:UUID', FormatUuid(Header."Document UUID"));
        Writer.Element('cbc:IssueDate', Format(Header."Issue Date", 0, 9));
        if Credit then
            Writer.Element('cbc:CreditNoteTypeCode', Header."Type Code")
        else begin
            if Header."Due Date" <> 0D then
                Writer.Element('cbc:DueDate', Format(Header."Due Date", 0, 9));
            Writer.Element('cbc:InvoiceTypeCode', Header."Type Code");
        end;
        Writer.Element('cbc:DocumentCurrencyCode', Header."Currency Code");
        if Header.IsForeignCurrency() then
            Writer.Element('cbc:TaxCurrencyCode', AedTxt);
        if Header."Buyer Reference" <> '' then
            Writer.Element('cbc:BuyerReference', Header."Buyer Reference");
        // IBG-14, required for summary invoices (ibr-138-ae) and used for continuous supplies.
        if (Header."Period Start" <> 0D) or (Header."Period End" <> 0D) then begin
            Writer.StartElement('cac:InvoicePeriod');
            if Header."Period Start" <> 0D then
                Writer.Element('cbc:StartDate', Format(Header."Period Start", 0, 9));
            if Header."Period End" <> 0D then
                Writer.Element('cbc:EndDate', Format(Header."Period End", 0, 9));
            Writer.EndElement();
        end;
        if Credit then
            WriteCreditReferences(Header);
        if Header.IsForeignCurrency() then
            WriteAedTotalReference(Header, Lines);

        Writer.StartElement('cac:AccountingSupplierParty');
        WriteParty(Header."Seller TIN", Header."Seller Street", Header."Seller City", '', Header."Seller Subdivision", Header."Seller Country",
            Header."Seller TRN", Header."Seller Name", Header."Seller Legal Reg. Type", Header."Seller Legal Reg. ID", Header."Seller Legal Reg. Authority");
        Writer.EndElement();
        Writer.StartElement('cac:AccountingCustomerParty');
        WriteParty(Header."Buyer Endpoint", Header."Buyer Street", Header."Buyer City", Header."Buyer Post Code", Header."Buyer Subdivision", Header."Buyer Country",
            Header."Buyer TRN", Header."Buyer Name", Header."Buyer Legal Reg. Type", Header."Buyer Legal Reg. ID", Header."Buyer Legal Reg. Authority");
        Writer.EndElement();
        // BTAE-01 free trade zone beneficiary (ibr-007-ae) and BTAE-14 principal for disclosed agent billing (ibr-137-ae).
        if Header."Beneficiary ID" <> '' then
            WritePartyIdentification('cac:BuyerCustomerParty', Header."Beneficiary ID");
        if Header."Principal ID" <> '' then
            WritePartyIdentification('cac:SellerSupplierParty', Header."Principal ID");

        // Exports (ibr-152-ae) and e-commerce supplies (ibr-142-ae) need the deliver-to address.
        if Header.IsExport() or Header.HasFlag(7) then
            WriteDelivery(Header);
        WritePaymentMeans(Header);
        if Header.IsForeignCurrency() then begin
            Writer.StartElement('cac:TaxExchangeRate');
            Writer.Element('cbc:SourceCurrencyCode', Header."Currency Code");
            Writer.Element('cbc:TargetCurrencyCode', AedTxt);
            Writer.Element('cbc:CalculationRate', Format(Header."AED Rate", 0, 9));
            Writer.EndElement();
        end;
        WriteTaxTotals(Header, Lines);
        WriteMonetaryTotal(Header, Lines);

        Lines.Reset();
        if Lines.FindSet() then
            repeat
                WriteLine(Header, Lines, Credit);
            until Lines.Next() = 0;

        Writer.EndElement();
        exit(Writer.GetText());
    end;

    local procedure WriteCreditReferences(var Header: Record "CIT UAE Doc. Header")
    begin
        if Header."Credit Reason" <> '' then begin
            Writer.StartElement('cac:DiscrepancyResponse');
            Writer.Element('cbc:ResponseCode', Header."Credit Reason");
            Writer.EndElement();
        end;
        if Header."Billing Reference No." = '' then
            exit;
        Writer.StartElement('cac:BillingReference');
        Writer.StartElement('cac:InvoiceDocumentReference');
        Writer.Element('cbc:ID', Header."Billing Reference No.");
        if Header."Billing Reference Date" <> 0D then
            Writer.Element('cbc:IssueDate', Format(Header."Billing Reference Date", 0, 9));
        Writer.EndElement();
        Writer.EndElement();
    end;

    /// <summary>BTAE-20: total with VAT in AED, required for documents in another currency (ibr-175-ae).</summary>
    local procedure WriteAedTotalReference(var Header: Record "CIT UAE Doc. Header"; var Lines: Record "CIT UAE Doc. Line")
    begin
        Writer.StartElement('cac:AdditionalDocumentReference');
        Writer.Element('cbc:ID', AedTxt);
        Writer.Element('cbc:DocumentTypeCode', 'aedtotal-incl-vat');
        Writer.Element('cbc:DocumentDescription', AedTxt + ' ' + FormatAmount(AedTotalInclVat(Header, Lines)));
        Writer.EndElement();
    end;

    local procedure WriteParty(Endpoint: Text; Street: Text; City: Text; PostCode: Text; Subdivision: Text; Country: Text; Trn: Text; Name: Text; LegalRegType: Enum "CIT UAE Legal Reg. Type"; LegalRegId: Text; LegalRegAuthority: Text)
    begin
        Writer.StartElement('cac:Party');
        Writer.ElementWithAttribute('cbc:EndpointID', 'schemeID', UaeSchemeTxt, Endpoint);
        Writer.StartElement('cac:PostalAddress');
        Writer.Element('cbc:StreetName', Street);
        Writer.Element('cbc:CityName', City);
        if PostCode <> '' then
            Writer.Element('cbc:PostalZone', PostCode);
        if Subdivision <> '' then
            Writer.Element('cbc:CountrySubentity', Subdivision);
        Writer.StartElement('cac:Country');
        Writer.Element('cbc:IdentificationCode', Country);
        Writer.EndElement();
        Writer.EndElement();
        if Trn <> '' then begin
            Writer.StartElement('cac:PartyTaxScheme');
            Writer.Element('cbc:CompanyID', Trn);
            WriteVatScheme();
            Writer.EndElement();
        end;
        Writer.StartElement('cac:PartyLegalEntity');
        Writer.Element('cbc:RegistrationName', Name);
        if LegalRegId <> '' then begin
            Writer.StartElement('cbc:CompanyID');
            Writer.AddAttribute('schemeAgencyID', LegalRegTypeCode(LegalRegType));
            // For a trade license this is the issuing authority (BTAE-11/12); for a passport, the issuing country (BTAE-18/19).
            if (LegalRegType in [LegalRegType::TL, LegalRegType::PAS]) and (LegalRegAuthority <> '') then
                Writer.AddAttribute('schemeAgencyName', LegalRegAuthority);
            Writer.WriteText(LegalRegId);
            Writer.EndElement();
        end;
        Writer.EndElement();
        Writer.EndElement();
    end;

    local procedure WritePartyIdentification(ElementName: Text; Id: Text)
    begin
        Writer.StartElement(ElementName);
        Writer.StartElement('cac:Party');
        Writer.StartElement('cac:PartyIdentification');
        Writer.Element('cbc:ID', Id);
        Writer.EndElement();
        Writer.EndElement();
        Writer.EndElement();
    end;

    local procedure WriteDelivery(var Header: Record "CIT UAE Doc. Header")
    begin
        Writer.StartElement('cac:Delivery');
        Writer.StartElement('cac:DeliveryLocation');
        Writer.StartElement('cac:Address');
        Writer.Element('cbc:StreetName', Header."Delivery Street");
        Writer.Element('cbc:CityName', Header."Delivery City");
        Writer.Element('cbc:CountrySubentity', Header."Delivery Subdivision");
        Writer.StartElement('cac:Country');
        Writer.Element('cbc:IdentificationCode', Header."Delivery Country");
        Writer.EndElement();
        Writer.EndElement();
        Writer.EndElement();
        Writer.EndElement();
    end;

    local procedure WritePaymentMeans(var Header: Record "CIT UAE Doc. Header")
    begin
        if Header."Payment Means Code" = '' then
            exit;
        Writer.StartElement('cac:PaymentMeans');
        Writer.Element('cbc:PaymentMeansCode', Header."Payment Means Code");
        if Header."Payee IBAN" <> '' then begin
            Writer.StartElement('cac:PayeeFinancialAccount');
            Writer.Element('cbc:ID', Header."Payee IBAN");
            Writer.EndElement();
        end;
        Writer.EndElement();
    end;

    local procedure WriteTaxTotals(var Header: Record "CIT UAE Doc. Header"; var Lines: Record "CIT UAE Doc. Line")
    var
        TempSubtotal: Record "CIT UAE Doc. Line" temporary;
        TotalVat: Decimal;
    begin
        BuildSubtotals(Lines, TempSubtotal);
        TempSubtotal.CalcSums("VAT Amount");
        TotalVat := TempSubtotal."VAT Amount";

        Writer.StartElement('cac:TaxTotal');
        Amount('cbc:TaxAmount', TotalVat, Header."Currency Code");
        if TempSubtotal.FindSet() then
            repeat
                Writer.StartElement('cac:TaxSubtotal');
                Amount('cbc:TaxableAmount', TempSubtotal."Line Amount", Header."Currency Code");
                Amount('cbc:TaxAmount', TempSubtotal."VAT Amount", Header."Currency Code");
                WriteTaxCategory('cac:TaxCategory', TempSubtotal."Tax Category", TempSubtotal."VAT %", TempSubtotal."Exemption Code", TempSubtotal."Exemption Reason");
                Writer.EndElement();
            until TempSubtotal.Next() = 0;
        Writer.EndElement();

        if Header.IsForeignCurrency() then begin
            // IBT-111: total VAT in the tax accounting currency.
            Writer.StartElement('cac:TaxTotal');
            Amount('cbc:TaxAmount', ToAed(Header, TotalVat), AedTxt);
            Writer.EndElement();
        end;
    end;

    /// <summary>Groups lines by tax category, rate and exemption code into one breakdown row each.</summary>
    local procedure BuildSubtotals(var Lines: Record "CIT UAE Doc. Line"; var TempSubtotal: Record "CIT UAE Doc. Line" temporary)
    var
        NextNo: Integer;
    begin
        TempSubtotal.Reset();
        TempSubtotal.DeleteAll();
        Lines.Reset();
        if not Lines.FindSet() then
            exit;
        repeat
            TempSubtotal.SetRange("Tax Category", Lines."Tax Category");
            TempSubtotal.SetRange("VAT %", Lines."VAT %");
            TempSubtotal.SetRange("Exemption Code", Lines."Exemption Code");
            if TempSubtotal.FindFirst() then begin
                TempSubtotal."Line Amount" += Round(Lines."Line Amount", 0.01);
                TempSubtotal."VAT Amount" += Round(Lines."VAT Amount", 0.01);
                TempSubtotal.Modify();
            end else begin
                NextNo += 1;
                TempSubtotal.Init();
                TempSubtotal."Line No." := NextNo;
                TempSubtotal."Tax Category" := Lines."Tax Category";
                TempSubtotal."VAT %" := Lines."VAT %";
                TempSubtotal."Exemption Code" := Lines."Exemption Code";
                TempSubtotal."Exemption Reason" := Lines."Exemption Reason";
                TempSubtotal."Line Amount" := Round(Lines."Line Amount", 0.01);
                TempSubtotal."VAT Amount" := Round(Lines."VAT Amount", 0.01);
                TempSubtotal.Insert();
            end;
        until Lines.Next() = 0;
        TempSubtotal.Reset();
    end;

    local procedure WriteMonetaryTotal(var Header: Record "CIT UAE Doc. Header"; var Lines: Record "CIT UAE Doc. Line")
    var
        TotalNet: Decimal;
        TotalVat: Decimal;
    begin
        CalcTotals(Lines, TotalNet, TotalVat);
        Writer.StartElement('cac:LegalMonetaryTotal');
        Amount('cbc:LineExtensionAmount', TotalNet, Header."Currency Code");
        Amount('cbc:TaxExclusiveAmount', TotalNet, Header."Currency Code");
        Amount('cbc:TaxInclusiveAmount', TotalNet + TotalVat, Header."Currency Code");
        Amount('cbc:PayableAmount', TotalNet + TotalVat, Header."Currency Code");
        Writer.EndElement();
    end;

    local procedure WriteLine(var Header: Record "CIT UAE Doc. Header"; var Lines: Record "CIT UAE Doc. Line"; Credit: Boolean)
    var
        Gross: Decimal;
        Net: Decimal;
    begin
        Net := Round(Lines."Line Amount", 0.01);
        Gross := Round(Lines.Quantity * Lines."Unit Price", 0.01);
        if Credit then
            Writer.StartElement('cac:CreditNoteLine')
        else
            Writer.StartElement('cac:InvoiceLine');
        Writer.Element('cbc:ID', Format(Lines."Line No.", 0, 9));
        if Credit then
            Writer.ElementWithAttribute('cbc:CreditedQuantity', 'unitCode', Lines."Unit Code", Format(Lines.Quantity, 0, 9))
        else
            Writer.ElementWithAttribute('cbc:InvoicedQuantity', 'unitCode', Lines."Unit Code", Format(Lines.Quantity, 0, 9));
        Amount('cbc:LineExtensionAmount', Net, Header."Currency Code");

        // Line and invoice discounts (and price rounding) as one line allowance or charge, so that
        // net amount = quantity x price - allowance + charge (ibr-147-ae).
        if Gross <> Net then begin
            Writer.StartElement('cac:AllowanceCharge');
            if Net > Gross then begin
                Writer.Element('cbc:ChargeIndicator', 'true');
                Writer.Element('cbc:AllowanceChargeReasonCode', 'ABK');
                Writer.Element('cbc:AllowanceChargeReason', 'Rounding');
            end else begin
                Writer.Element('cbc:ChargeIndicator', 'false');
                Writer.Element('cbc:AllowanceChargeReasonCode', '95');
                Writer.Element('cbc:AllowanceChargeReason', 'Discount');
            end;
            Amount('cbc:Amount', Abs(Gross - Net), Header."Currency Code");
            Writer.EndElement();
        end;

        Writer.StartElement('cac:Item');
        Writer.Element('cbc:Description', Lines.Description);
        Writer.Element('cbc:Name', Lines.Name);
        // IBT-157 GTIN, required for reverse charge lines (ibr-174-ae).
        if Lines.GTIN <> '' then begin
            Writer.StartElement('cac:StandardItemIdentification');
            Writer.ElementWithAttribute('cbc:ID', 'schemeID', '0160', Lines.GTIN);
            Writer.EndElement();
        end;
        if Lines."Service Accounting Code" <> '' then begin
            Writer.StartElement('cac:AdditionalItemIdentification');
            Writer.ElementWithAttribute('cbc:ID', 'schemeID', 'SAC', Lines."Service Accounting Code");
            Writer.EndElement();
        end;
        if (Lines."Item Type" <> Lines."Item Type"::" ") or (Lines."RCM Goods Type" <> '') then begin
            Writer.StartElement('cac:CommodityClassification');
            // BTAE-09 type of goods under reverse charge (ibr-166-ae); UBL order is NatureCode, CommodityCode, ItemClassificationCode.
            if Lines."RCM Goods Type" <> '' then
                Writer.Element('cbc:NatureCode', Lines."RCM Goods Type");
            if Lines."Item Type" <> Lines."Item Type"::" " then
                Writer.Element('cbc:CommodityCode', ItemTypeCode(Lines."Item Type"));
            if Lines."HS Code" <> '' then
                Writer.ElementWithAttribute('cbc:ItemClassificationCode', 'listID', 'HS', Lines."HS Code");
            Writer.EndElement();
        end;
        WriteTaxCategory('cac:ClassifiedTaxCategory', Lines."Tax Category", Lines."VAT %", Lines."Exemption Code", '');
        Writer.EndElement();

        // Gross price (IBT-148) is the base amount of a zero price allowance; it is mandatory (ibr-126-ae).
        Writer.StartElement('cac:Price');
        Writer.ElementWithAttribute('cbc:PriceAmount', 'currencyID', Header."Currency Code", Format(Lines."Unit Price", 0, 9));
        Writer.ElementWithAttribute('cbc:BaseQuantity', 'unitCode', Lines."Unit Code", '1');
        Writer.StartElement('cac:AllowanceCharge');
        Writer.Element('cbc:ChargeIndicator', 'false');
        Amount('cbc:Amount', 0, Header."Currency Code");
        Writer.ElementWithAttribute('cbc:BaseAmount', 'currencyID', Header."Currency Code", Format(Lines."Unit Price", 0, 9));
        Writer.EndElement();
        Writer.EndElement();

        // BTAE-10 line amount with VAT and BTAE-08 line VAT; no VAT amount for exempt lines (ibr-163-ae).
        Writer.StartElement('cac:ItemPriceExtension');
        Amount('cbc:Amount', Net + Round(Lines."VAT Amount", 0.01), Header."Currency Code");
        if Lines."Tax Category" <> 'E' then begin
            Writer.StartElement('cac:TaxTotal');
            Amount('cbc:TaxAmount', Round(Lines."VAT Amount", 0.01), Header."Currency Code");
            Writer.EndElement();
        end;
        Writer.EndElement();

        Writer.EndElement();
    end;

    local procedure WriteTaxCategory(ElementName: Text; Category: Code[2]; Percent: Decimal; ExemptionCode: Code[20]; ExemptionReason: Text)
    begin
        Writer.StartElement(ElementName);
        Writer.Element('cbc:ID', Category);
        // No rate for exempt (ibr-121-ae) and out-of-scope (aligned-ibrp-o-05) categories.
        if not (Category in ['E', 'O']) then
            Writer.Element('cbc:Percent', FormatPercent(Percent));
        if ExemptionCode <> '' then
            Writer.Element('cbc:TaxExemptionReasonCode', ExemptionCode);
        if ExemptionReason <> '' then
            Writer.Element('cbc:TaxExemptionReason', ExemptionReason);
        WriteVatScheme();
        Writer.EndElement();
    end;

    local procedure WriteVatScheme()
    begin
        Writer.StartElement('cac:TaxScheme');
        Writer.Element('cbc:ID', VatTxt);
        Writer.EndElement();
    end;

    local procedure Amount(ElementName: Text; Value: Decimal; CurrencyCode: Text)
    begin
        Writer.ElementWithAttribute(ElementName, 'currencyID', CurrencyCode, FormatAmount(Value));
    end;

    procedure CalcTotals(var Lines: Record "CIT UAE Doc. Line"; var TotalNet: Decimal; var TotalVat: Decimal)
    begin
        TotalNet := 0;
        TotalVat := 0;
        Lines.Reset();
        if Lines.FindSet() then
            repeat
                TotalNet += Round(Lines."Line Amount", 0.01);
                TotalVat += Round(Lines."VAT Amount", 0.01);
            until Lines.Next() = 0;
    end;

    /// <summary>Total with VAT in AED: each line converted and rounded, then summed.</summary>
    procedure AedTotalInclVat(var Header: Record "CIT UAE Doc. Header"; var Lines: Record "CIT UAE Doc. Line") Total: Decimal
    begin
        Lines.Reset();
        if Lines.FindSet() then
            repeat
                Total += ToAed(Header, Round(Lines."Line Amount", 0.01) + Round(Lines."VAT Amount", 0.01));
            until Lines.Next() = 0;
    end;

    local procedure ToAed(var Header: Record "CIT UAE Doc. Header"; Value: Decimal): Decimal
    begin
        if not Header.IsForeignCurrency() then
            exit(Value);
        exit(Round(Value * Header."AED Rate", 0.01));
    end;

    procedure FormatAmount(Value: Decimal): Text
    begin
        exit(Format(Round(Value, 0.01), 0, '<Precision,2:2><Standard Format,9>'));
    end;

    local procedure FormatPercent(Value: Decimal): Text
    begin
        exit(Format(Value, 0, '<Precision,0:2><Standard Format,9>'));
    end;

    local procedure FormatUuid(Value: Guid): Text
    begin
        exit(LowerCase(DelChr(Format(Value), '=', '{}')));
    end;

    local procedure LegalRegTypeCode(Value: Enum "CIT UAE Legal Reg. Type"): Text
    begin
        case Value of
            Value::TL:
                exit('TL');
            Value::EID:
                exit('EID');
            Value::PAS:
                exit('PAS');
            Value::CD:
                exit('CD');
        end;
        exit('');
    end;

    local procedure ItemTypeCode(Value: Enum "CIT UAE Item Type"): Text
    begin
        case Value of
            Value::G:
                exit('G');
            Value::S:
                exit('S');
            Value::B:
                exit('B');
        end;
        exit('');
    end;
}
