namespace CloudIT.EInvoicing.KSA;

using CloudIT.EInvoicing.Core;

/// <summary>
/// Serializes the document buffer to ZATCA UBL 2.1 (XML Implementation Standard).
/// Called twice with the same data: once without the signature parts, which gives exactly
/// the text ZATCA hashes (UBLExtensions, cac:Signature and the QR reference removed, then C14N),
/// and once with them, which gives the document we send.
/// </summary>
codeunit 70100013 "CIT ZATCA UBL Builder"
{
    Access = Public;

    var
        Writer: Codeunit "CIT Canonical Xml Writer";
        UblNsTxt: Label 'urn:oasis:names:specification:ubl:schema:xsd:Invoice-2', Locked = true;
        CacNsTxt: Label 'urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2', Locked = true;
        CbcNsTxt: Label 'urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2', Locked = true;
        ExtNsTxt: Label 'urn:oasis:names:specification:ubl:schema:xsd:CommonExtensionComponents-2', Locked = true;

    /// <summary>
    /// SignatureExtension: the canonical ext:UBLExtensions fragment from "CIT ZATCA Signer".
    /// QrBase64: the QR payload. Pass both empty to get the hash input.
    /// </summary>
    procedure Build(var Header: Record "CIT ZATCA Doc. Header"; var Lines: Record "CIT ZATCA Doc. Line"; SignatureExtension: Text; QrBase64: Text): Text
    var
        Signed: Boolean;
    begin
        Signed := SignatureExtension <> '';
        Writer.Reset();
        Writer.StartElement('Invoice');
        Writer.AddNamespace('', UblNsTxt);
        Writer.AddNamespace('cac', CacNsTxt);
        Writer.AddNamespace('cbc', CbcNsTxt);
        Writer.AddNamespace('ext', ExtNsTxt);
        if Signed then
            Writer.WriteCanonicalFragment(SignatureExtension);

        Writer.Element('cbc:ProfileID', 'reporting:1.0');
        Writer.Element('cbc:ID', Header."Document No.");
        Writer.Element('cbc:UUID', LowerCase(DelChr(Format(Header."Document UUID"), '=', '{}')));
        Writer.Element('cbc:IssueDate', Format(Header."Issue Date", 0, 9));
        Writer.Element('cbc:IssueTime', FormatTime(Header."Issue Time"));
        Writer.ElementWithAttribute('cbc:InvoiceTypeCode', 'name', InvoiceTypeName(Header), Header."Type Code");
        Writer.Element('cbc:DocumentCurrencyCode', Header."Currency Code");
        Writer.Element('cbc:TaxCurrencyCode', 'SAR');
        if Header."Billing Reference No." <> '' then begin
            Writer.StartElement('cac:BillingReference');
            Writer.StartElement('cac:InvoiceDocumentReference');
            Writer.Element('cbc:ID', Header."Billing Reference No.");
            Writer.EndElement();
            Writer.EndElement();
        end;
        WriteAdditionalReferences(Header, QrBase64);
        if Signed then begin
            Writer.StartElement('cac:Signature');
            Writer.Element('cbc:ID', 'urn:oasis:names:specification:ubl:signature:Invoice');
            Writer.Element('cbc:SignatureMethod', 'urn:oasis:names:specification:ubl:dsig:enveloped:xades');
            Writer.EndElement();
        end;
        WriteSeller(Header);
        WriteBuyer(Header);
        if Header."Supply Date" <> 0D then begin
            Writer.StartElement('cac:Delivery');
            Writer.Element('cbc:ActualDeliveryDate', Format(Header."Supply Date", 0, 9));
            Writer.EndElement();
        end;
        Writer.StartElement('cac:PaymentMeans');
        Writer.Element('cbc:PaymentMeansCode', Header."Payment Means Code");
        if Header."Instruction Note" <> '' then
            Writer.Element('cbc:InstructionNote', Header."Instruction Note");
        Writer.EndElement();
        if Header."Document Allowance" <> 0 then
            WriteDocumentAllowance(Header);
        WriteTaxTotals(Header, Lines);
        WriteMonetaryTotal(Header, Lines);
        if Lines.FindSet() then
            repeat
                WriteLine(Header, Lines);
            until Lines.Next() = 0;
        Writer.EndElement();
        exit(Writer.GetText());
    end;

    local procedure WriteAdditionalReferences(var Header: Record "CIT ZATCA Doc. Header"; QrBase64: Text)
    begin
        Writer.StartElement('cac:AdditionalDocumentReference');
        Writer.Element('cbc:ID', 'ICV');
        Writer.Element('cbc:UUID', Format(Header.ICV, 0, 9));
        Writer.EndElement();

        Writer.StartElement('cac:AdditionalDocumentReference');
        Writer.Element('cbc:ID', 'PIH');
        Writer.StartElement('cac:Attachment');
        Writer.ElementWithAttribute('cbc:EmbeddedDocumentBinaryObject', 'mimeCode', 'text/plain', Header.PIH);
        Writer.EndElement();
        Writer.EndElement();

        if QrBase64 <> '' then begin
            Writer.StartElement('cac:AdditionalDocumentReference');
            Writer.Element('cbc:ID', 'QR');
            Writer.StartElement('cac:Attachment');
            Writer.ElementWithAttribute('cbc:EmbeddedDocumentBinaryObject', 'mimeCode', 'text/plain', QrBase64);
            Writer.EndElement();
            Writer.EndElement();
        end;
    end;

    local procedure WriteSeller(var Header: Record "CIT ZATCA Doc. Header")
    begin
        Writer.StartElement('cac:AccountingSupplierParty');
        Writer.StartElement('cac:Party');
        if Header."Seller ID" <> '' then begin
            Writer.StartElement('cac:PartyIdentification');
            Writer.ElementWithAttribute('cbc:ID', 'schemeID', Header."Seller ID Scheme", Header."Seller ID");
            Writer.EndElement();
        end;
        WriteAddress(Header."Seller Street", Header."Seller Building No.", Header."Seller Additional No.", Header."Seller District", Header."Seller City", Header."Seller Postal Code", Header."Seller Country");
        WriteTaxScheme(Header."Seller VAT No.");
        WriteLegalEntity(Header."Seller Name");
        Writer.EndElement();
        Writer.EndElement();
    end;

    local procedure WriteBuyer(var Header: Record "CIT ZATCA Doc. Header")
    begin
        Writer.StartElement('cac:AccountingCustomerParty');
        Writer.StartElement('cac:Party');
        if Header."Buyer ID" <> '' then begin
            Writer.StartElement('cac:PartyIdentification');
            Writer.ElementWithAttribute('cbc:ID', 'schemeID', Header."Buyer ID Scheme", Header."Buyer ID");
            Writer.EndElement();
        end;
        if (Header."Buyer Street" <> '') or (Header."Buyer City" <> '') then
            WriteAddress(Header."Buyer Street", Header."Buyer Building No.", Header."Buyer Additional No.", Header."Buyer District", Header."Buyer City", Header."Buyer Postal Code", Header."Buyer Country");
        if Header."Buyer VAT No." <> '' then
            WriteTaxScheme(Header."Buyer VAT No.")
        else begin
            Writer.StartElement('cac:PartyTaxScheme');
            WriteVatScheme();
            Writer.EndElement();
        end;
        if Header."Buyer Name" <> '' then
            WriteLegalEntity(Header."Buyer Name");
        Writer.EndElement();
        Writer.EndElement();
    end;

    local procedure WriteAddress(Street: Text; BuildingNo: Text; AdditionalNo: Text; District: Text; City: Text; PostalCode: Text; Country: Text)
    begin
        Writer.StartElement('cac:PostalAddress');
        OptionalElement('cbc:StreetName', Street);
        OptionalElement('cbc:BuildingNumber', BuildingNo);
        OptionalElement('cbc:PlotIdentification', AdditionalNo);
        OptionalElement('cbc:CitySubdivisionName', District);
        OptionalElement('cbc:CityName', City);
        OptionalElement('cbc:PostalZone', PostalCode);
        Writer.StartElement('cac:Country');
        Writer.Element('cbc:IdentificationCode', Country);
        Writer.EndElement();
        Writer.EndElement();
    end;

    local procedure WriteTaxScheme(VatNo: Text)
    begin
        Writer.StartElement('cac:PartyTaxScheme');
        Writer.Element('cbc:CompanyID', VatNo);
        WriteVatScheme();
        Writer.EndElement();
    end;

    local procedure WriteVatScheme()
    begin
        Writer.StartElement('cac:TaxScheme');
        Writer.Element('cbc:ID', 'VAT');
        Writer.EndElement();
    end;

    local procedure WriteLegalEntity(Name: Text)
    begin
        Writer.StartElement('cac:PartyLegalEntity');
        Writer.Element('cbc:RegistrationName', Name);
        Writer.EndElement();
    end;

    local procedure WriteDocumentAllowance(var Header: Record "CIT ZATCA Doc. Header")
    begin
        Writer.StartElement('cac:AllowanceCharge');
        Writer.Element('cbc:ChargeIndicator', 'false');
        Writer.Element('cbc:AllowanceChargeReason', 'discount');
        Amount('cbc:Amount', Header."Document Allowance", Header."Currency Code");
        WriteTaxCategory(Header."Allowance VAT Category", Header."Allowance VAT %", '', '');
        Writer.EndElement();
    end;

    local procedure WriteTaxTotals(var Header: Record "CIT ZATCA Doc. Header"; var Lines: Record "CIT ZATCA Doc. Line")
    var
        TempSubtotal: Record "CIT ZATCA Doc. Line" temporary;
        TotalVat: Decimal;
    begin
        BuildSubtotals(Header, Lines, TempSubtotal);
        TempSubtotal.CalcSums("VAT Amount");
        TotalVat := TempSubtotal."VAT Amount";

        // First TaxTotal: VAT in SAR, amount only (BR-KSA-EN16931-09).
        Writer.StartElement('cac:TaxTotal');
        Amount('cbc:TaxAmount', ToSar(Header, TotalVat), 'SAR');
        Writer.EndElement();

        // Second TaxTotal: in document currency, with one subtotal per category and rate.
        Writer.StartElement('cac:TaxTotal');
        Amount('cbc:TaxAmount', TotalVat, Header."Currency Code");
        if TempSubtotal.FindSet() then
            repeat
                Writer.StartElement('cac:TaxSubtotal');
                Amount('cbc:TaxableAmount', TempSubtotal."Line Amount", Header."Currency Code");
                Amount('cbc:TaxAmount', TempSubtotal."VAT Amount", Header."Currency Code");
                WriteTaxCategory(TempSubtotal."VAT Category", TempSubtotal."VAT %", TempSubtotal."Exemption Code", TempSubtotal."Exemption Reason");
                Writer.EndElement();
            until TempSubtotal.Next() = 0;
        Writer.EndElement();
    end;

    /// <summary>One subtotal per VAT category and rate; VAT is rounded on the subtotal, as ZATCA validates it.</summary>
    local procedure BuildSubtotals(var Header: Record "CIT ZATCA Doc. Header"; var Lines: Record "CIT ZATCA Doc. Line"; var TempSubtotal: Record "CIT ZATCA Doc. Line" temporary)
    var
        NextNo: Integer;
    begin
        if Lines.FindSet() then
            repeat
                TempSubtotal.SetRange("VAT Category", Lines."VAT Category");
                TempSubtotal.SetRange("VAT %", Lines."VAT %");
                if TempSubtotal.FindFirst() then begin
                    TempSubtotal."Line Amount" += Lines."Line Amount";
                    TempSubtotal.Modify();
                end else begin
                    NextNo += 1;
                    TempSubtotal.Init();
                    TempSubtotal."Line No." := NextNo;
                    TempSubtotal."VAT Category" := Lines."VAT Category";
                    TempSubtotal."VAT %" := Lines."VAT %";
                    TempSubtotal."Exemption Code" := Lines."Exemption Code";
                    TempSubtotal."Exemption Reason" := Lines."Exemption Reason";
                    TempSubtotal."Line Amount" := Lines."Line Amount";
                    TempSubtotal.Insert();
                end;
            until Lines.Next() = 0;
        TempSubtotal.Reset();
        if TempSubtotal.FindSet() then
            repeat
                if (Header."Document Allowance" <> 0) and (TempSubtotal."VAT Category" = Header."Allowance VAT Category") and (TempSubtotal."VAT %" = Header."Allowance VAT %") then
                    TempSubtotal."Line Amount" -= Header."Document Allowance";
                TempSubtotal."VAT Amount" := Round(TempSubtotal."Line Amount" * TempSubtotal."VAT %" / 100, 0.01);
                TempSubtotal.Modify();
            until TempSubtotal.Next() = 0;
    end;

    local procedure WriteMonetaryTotal(var Header: Record "CIT ZATCA Doc. Header"; var Lines: Record "CIT ZATCA Doc. Line")
    var
        TempSubtotal: Record "CIT ZATCA Doc. Line" temporary;
        LineTotal: Decimal;
        TaxExclusive: Decimal;
        TaxInclusive: Decimal;
    begin
        Lines.CalcSums("Line Amount");
        LineTotal := Lines."Line Amount";
        BuildSubtotals(Header, Lines, TempSubtotal);
        TempSubtotal.CalcSums("VAT Amount");
        TaxExclusive := LineTotal - Header."Document Allowance";
        TaxInclusive := TaxExclusive + TempSubtotal."VAT Amount";

        Writer.StartElement('cac:LegalMonetaryTotal');
        Amount('cbc:LineExtensionAmount', LineTotal, Header."Currency Code");
        Amount('cbc:TaxExclusiveAmount', TaxExclusive, Header."Currency Code");
        Amount('cbc:TaxInclusiveAmount', TaxInclusive, Header."Currency Code");
        Amount('cbc:AllowanceTotalAmount', Header."Document Allowance", Header."Currency Code");
        Amount('cbc:PrepaidAmount', Header."Prepaid Amount", Header."Currency Code");
        Amount('cbc:PayableAmount', TaxInclusive - Header."Prepaid Amount", Header."Currency Code");
        Writer.EndElement();
    end;

    local procedure WriteLine(var Header: Record "CIT ZATCA Doc. Header"; var Lines: Record "CIT ZATCA Doc. Line")
    begin
        Writer.StartElement('cac:InvoiceLine');
        Writer.Element('cbc:ID', Format(Lines."Line No.", 0, 9));
        Writer.ElementWithAttribute('cbc:InvoicedQuantity', 'unitCode', Lines."Unit Code", Format(Lines.Quantity, 0, 9));
        Amount('cbc:LineExtensionAmount', Lines."Line Amount", Header."Currency Code");
        // Line discount (line and invoice discount from Business Central) as a line-level allowance:
        // LineExtensionAmount = Quantity x PriceAmount - allowance.
        if Lines."Line Allowance" <> 0 then begin
            Writer.StartElement('cac:AllowanceCharge');
            Writer.Element('cbc:ChargeIndicator', 'false');
            Writer.Element('cbc:AllowanceChargeReason', 'discount');
            Amount('cbc:Amount', Lines."Line Allowance", Header."Currency Code");
            Writer.EndElement();
        end;
        Writer.StartElement('cac:TaxTotal');
        Amount('cbc:TaxAmount', Lines."VAT Amount", Header."Currency Code");
        Amount('cbc:RoundingAmount', Lines."Line Amount" + Lines."VAT Amount", Header."Currency Code");
        Writer.EndElement();
        Writer.StartElement('cac:Item');
        Writer.Element('cbc:Name', Lines.Description);
        Writer.StartElement('cac:ClassifiedTaxCategory');
        Writer.Element('cbc:ID', Lines."VAT Category");
        Writer.Element('cbc:Percent', FormatPercent(Lines."VAT %"));
        WriteVatScheme();
        Writer.EndElement();
        Writer.EndElement();
        Writer.StartElement('cac:Price');
        Amount('cbc:PriceAmount', Lines."Unit Price", Header."Currency Code");
        Writer.EndElement();
        Writer.EndElement();
    end;

    local procedure WriteTaxCategory(Category: Code[2]; Percent: Decimal; ExemptionCode: Code[20]; ExemptionReason: Text)
    begin
        Writer.StartElement('cac:TaxCategory');
        Writer.StartElement('cbc:ID');
        Writer.AddAttribute('schemeAgencyID', '6');
        Writer.AddAttribute('schemeID', 'UN/ECE 5305');
        Writer.WriteText(Category);
        Writer.EndElement();
        Writer.Element('cbc:Percent', FormatPercent(Percent));
        OptionalElement('cbc:TaxExemptionReasonCode', ExemptionCode);
        OptionalElement('cbc:TaxExemptionReason', ExemptionReason);
        Writer.StartElement('cac:TaxScheme');
        Writer.StartElement('cbc:ID');
        Writer.AddAttribute('schemeAgencyID', '6');
        Writer.AddAttribute('schemeID', 'UN/ECE 5153');
        Writer.WriteText('VAT');
        Writer.EndElement();
        Writer.EndElement();
        Writer.EndElement();
    end;

    local procedure Amount(Name: Text; Value: Decimal; CurrencyCode: Code[3])
    begin
        Writer.ElementWithAttribute(Name, 'currencyID', CurrencyCode, FormatAmount(Value));
    end;

    local procedure OptionalElement(Name: Text; Value: Text)
    begin
        if Value <> '' then
            Writer.Element(Name, Value);
    end;

    local procedure ToSar(var Header: Record "CIT ZATCA Doc. Header"; Value: Decimal): Decimal
    begin
        if (Header."Currency Code" = 'SAR') or (Header."Currency Factor" = 0) then
            exit(Value);
        exit(Round(Value / Header."Currency Factor", 0.01));
    end;

    /// <summary>Seven-character subtype: 01 standard or 02 simplified, then third-party, nominal, export, summary, self-billed flags.</summary>
    local procedure InvoiceTypeName(var Header: Record "CIT ZATCA Doc. Header"): Text
    begin
        if Header.Simplified then
            exit('0200000');
        exit('0100000');
    end;

    /// <summary>Totals exactly as written to the XML, for the QR code and the layouts.</summary>
    procedure CalcTotals(var Header: Record "CIT ZATCA Doc. Header"; var Lines: Record "CIT ZATCA Doc. Line"; var TaxInclusive: Decimal; var TotalVat: Decimal)
    var
        TempSubtotal: Record "CIT ZATCA Doc. Line" temporary;
    begin
        BuildSubtotals(Header, Lines, TempSubtotal);
        TempSubtotal.CalcSums("VAT Amount");
        TotalVat := TempSubtotal."VAT Amount";
        Lines.CalcSums("Line Amount");
        TaxInclusive := Lines."Line Amount" - Header."Document Allowance" + TotalVat;
    end;

    procedure FormatAmount(Value: Decimal): Text
    begin
        // Invariant XML number format with exactly two decimals, for example 1108.90.
        exit(Format(Round(Value, 0.01), 0, '<Precision,2:2><Standard Format,9>'));
    end;

    local procedure FormatPercent(Value: Decimal): Text
    begin
        exit(Format(Value, 0, '<Precision,2:2><Standard Format,9>'));
    end;

    local procedure FormatTime(Value: Time): Text
    begin
        exit(Format(Value, 0, '<Hours24,2><Filler Character,0>:<Minutes,2>:<Seconds,2>'));
    end;
}
