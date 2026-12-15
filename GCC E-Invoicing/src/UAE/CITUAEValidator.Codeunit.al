namespace CloudIT.EInvoicing.UAE;

/// <summary>
/// Pre-send validation against the UAE mandatory fields (v1.1, 28 Oct 2026) and the PINT AE
/// rules that apply to what this module sends. It collects every finding instead of stopping
/// at the first, so the user can fix a document in one pass. References are PINT AE field
/// IDs (IBT, BTAE) or rule IDs (ibr-...-ae) from the official schematron.
/// </summary>
codeunit 70827777 "CIT UAE Validator"
{
    Access = Public;

    var
        NextEntryNo: Integer;
        RequiredErr: Label '%1 is required.', Comment = '%1 = field description';
        SetupTxt: Label 'UAE E-Invoicing Setup';
        CompanyTxt: Label 'Company Information';
        CustomerTxt: Label 'Customer card';
        DocumentTxt: Label 'Sales document';
        VatSetupTxt: Label 'VAT Posting Setup';
        ItemTxt: Label 'Item card';
        CurrencyTxt: Label 'Currencies';
        TinFormatErr: Label '%1 must be 10 digits starting with 1 (the TIN).', Comment = '%1 = field description';
        TrnFormatErr: Label '%1 must be 15 digits, start with 1 and end with 03 (the TRN).', Comment = '%1 = field description';
        EmirateErr: Label '%1 must be one of AUH, DXB, SHJ, UAQ, FUJ, AJM, RAK.', Comment = '%1 = field description';
        TransactionTypeErr: Label 'The UAE transaction type must be 8 characters of 0 and 1, for example 00000000.';
        ExportFlagErr: Label 'The customer is set up as an export buyer without a Peppol ID, so the export flag (last of the 8 transaction type flags) must be 1.';
        UnsupportedFlagErr: Label 'Transaction type flag "%1" is not supported yet by this connector.', Comment = '%1 = flag name';
        ConsumerErr: Label 'The customer is a consumer, which is out of scope for UAE e-invoicing. Use a document sending profile without e-documents for this customer.';
        RateErr: Label 'The exchange rate to AED is missing for currency %1. When the local currency is not AED, set up currency AED with exchange rates for the document date.', Comment = '%1 = currency code';
        NoLinesErr: Label 'The document has no lines with a quantity.';
        CategoryErr: Label 'Set the UAE tax category (S, Z, E or O) for VAT posting setup %1.', Comment = '%1 = VAT bus. / prod. posting group';
        UnsupportedCategoryErr: Label 'Tax category %1 (VAT posting setup %2) is not supported. Use S, Z, E, O or AE; the margin scheme (N) and sales tax are not supported yet.', Comment = '%1 = category, %2 = posting groups';
        RcmGoodsErr: Label 'Reverse charge (AE) lines need the reverse charge goods type DL8.48.8.1, DL8.48.8.2, DL8.48.3.1, DL8.48.3.2 or DL8.48.3.3 (VAT posting setup %1).', Comment = '%1 = posting groups';
        GtinErr: Label 'Reverse charge (AE) lines need the item GTIN (IBT-157) on the item card.';
        ReverseChargeBuyerTrnErr: Label 'Reverse charge (AE) lines need the buyer TRN (IBT-048).';
        BeneficiaryTxt: Label 'Free trade zone beneficiary ID (BTAE-01)';
        PrincipalTxt: Label 'Principal TRN for disclosed agent billing (BTAE-14)';
        PrincipalSameErr: Label 'The principal TRN must differ from your own TRN for disclosed agent billing.';
        PeriodTxt: Label 'Invoice period start and end (IBG-14) for a summary invoice';
        PeriodOrderErr: Label 'The invoice period end must not be before its start.';
        EcommerceDeliveryTxt: Label 'Deliver-to street, city and emirate or state for e-commerce supplies (IBT-075, IBT-077, IBT-079)';
        StandardRateErr: Label 'Category S needs a VAT rate above zero (VAT posting setup %1).', Comment = '%1 = posting groups';
        ZeroRateErr: Label 'Category Z needs a VAT rate of zero (VAT posting setup %1).', Comment = '%1 = posting groups';
        ExemptionErr: Label 'Category E needs an exemption reason code DL8.46.1 to DL8.46.4 (VAT posting setup %1).', Comment = '%1 = posting groups';
        HsCodeErr: Label 'Items of type goods need an HS code.';
        SacErr: Label 'Items of type services need a service accounting code.';
        OnlyExemptErr: Label 'A tax invoice or credit note must have at least one line that is not exempt (E) or out of scope (O).';
        CreditReasonErr: Label 'The credit note reason must be one of DL8.61.1.A to DL8.61.1.E, or VD.';
        IbanErr: Label 'Payment means 30 (credit transfer) needs the company IBAN.';
        LegalAuthorityErr: Label '%1 needs the issuing authority for a trade license, or the passport country for a passport.', Comment = '%1 = party';
        SellerNameTxt: Label 'Seller name (IBT-027)';
        SellerTinTxt: Label 'Seller TIN, electronic address (IBT-034)';
        SellerTrnTxt: Label 'Seller TRN (IBT-031)';
        SellerLegalIdTxt: Label 'Seller legal registration ID (IBT-030)';
        SellerLegalTypeTxt: Label 'Seller legal registration type (BTAE-15)';
        SellerStreetTxt: Label 'Seller address line 1 (IBT-035)';
        SellerCityTxt: Label 'Seller city (IBT-037)';
        SellerEmirateTxt: Label 'Seller emirate (IBT-039)';
        SellerTxt: Label 'Seller';
        BuyerTxt: Label 'Buyer';
        BuyerNameTxt: Label 'Buyer name (IBT-044)';
        BuyerTinTxt: Label 'Buyer TIN, electronic address (IBT-049)';
        BuyerTrnTxt: Label 'Buyer TRN (IBT-048)';
        BuyerLegalIdTxt: Label 'Buyer legal registration ID (IBT-047)';
        BuyerLegalTypeTxt: Label 'Buyer legal registration type (BTAE-16)';
        BuyerIdOrTrnTxt: Label 'Buyer TRN (IBT-048) or legal registration ID (IBT-047)';
        BuyerStreetTxt: Label 'Buyer address line 1 (IBT-050)';
        BuyerCityTxt: Label 'Buyer city (IBT-052)';
        BuyerSubdivisionTxt: Label 'Buyer emirate or state (IBT-054)';
        BuyerEmirateTxt: Label 'Buyer emirate (IBT-054)';
        DueDateTxt: Label 'Payment due date (IBT-009)';
        PaymentMeansTxt: Label 'Payment means code (IBT-081)';
        BillingRefTxt: Label 'Preceding invoice (IBG-03): Applies-to Doc. No. or UAE original invoice no.';
        DeliveryTxt: Label 'Deliver-to street, city and state for exports (IBT-075, IBT-077, IBT-079)';
        ItemNameTxt: Label 'Item name (IBT-153)';
        IssueDateTxt: Label 'Invoice date (IBT-002)';
        MarginSchemeTxt: Label 'Margin scheme';

    /// <summary>Validates a mapped document. Returns true when there are no findings.</summary>
    procedure Validate(var Header: Record "CIT UAE Doc. Header"; var Lines: Record "CIT UAE Doc. Line"; var Issues: Record "CIT UAE Validation Issue"): Boolean
    begin
        Issues.Reset();
        Issues.DeleteAll();
        NextEntryNo := 0;
        CheckDocument(Header, Issues);
        CheckSeller(Header, Issues);
        CheckBuyer(Header, Issues);
        CheckLines(Header, Lines, Issues);
        exit(Issues.IsEmpty());
    end;

    local procedure CheckDocument(var Header: Record "CIT UAE Doc. Header"; var Issues: Record "CIT UAE Validation Issue")
    var
        Flags: Text;
    begin
        if Header."Issue Date" = 0D then
            AddRequired(Issues, 'IBT-002', IssueDateTxt, DocumentTxt);
        if Header.IsForeignCurrency() and (Header."AED Rate" <= 0) then
            Add(Issues, 'ibr-159-ae', StrSubstNo(RateErr, Header."Currency Code"), 0, CurrencyTxt);

        Flags := Header."Transaction Type";
        if (StrLen(Flags) <> 8) or (DelChr(Flags, '=', '01') <> '') then
            Add(Issues, 'ibr-154-ae', TransactionTypeErr, 0, DocumentTxt)
        else begin
            // The margin scheme needs category N with the margin as taxable amount, which this release does not calculate.
            CheckFlagSupported(Issues, Flags, 3, MarginSchemeTxt);
            CheckSpecialSupply(Header, Issues);
        end;

        if Header.IsCreditNote() then begin
            if not IsCreditReason(Header."Credit Reason") then
                Add(Issues, 'ibr-158-ae', CreditReasonErr, 0, DocumentTxt);
            if (Header."Billing Reference No." = '') and (Header."Credit Reason" <> 'VD') then
                AddRequired(Issues, 'ibr-055-ae', BillingRefTxt, DocumentTxt);
        end else
            // A deemed supply has no consideration, so no due date or payment means (ibr-127-ae, ibr-191-ae).
            if not Header.HasFlag(2) then begin
                if Header."Due Date" = 0D then
                    AddRequired(Issues, 'ibr-127-ae', DueDateTxt, DocumentTxt);
                if Header."Payment Means Code" = '' then
                    AddRequired(Issues, 'ibr-191-ae', PaymentMeansTxt, SetupTxt);
            end;
        if (Header."Payment Means Code" = '30') and (Header."Payee IBAN" = '') then
            Add(Issues, 'ibr-192-ae', IbanErr, 0, CompanyTxt);

        if Header.IsExport() and (Header."Delivery Country" <> 'AE') then
            if (Header."Delivery Street" = '') or (Header."Delivery City" = '') or (Header."Delivery Subdivision" = '') then
                AddRequired(Issues, 'ibr-152-ae', DeliveryTxt, DocumentTxt);
    end;

    local procedure CheckSpecialSupply(var Header: Record "CIT UAE Doc. Header"; var Issues: Record "CIT UAE Validation Issue")
    begin
        if Header.HasFlag(1) and (Header."Beneficiary ID" = '') then
            AddRequired(Issues, 'ibr-007-ae', BeneficiaryTxt, DocumentTxt);
        if Header.HasFlag(4) and ((Header."Period Start" = 0D) or (Header."Period End" = 0D)) then
            AddRequired(Issues, 'ibr-138-ae', PeriodTxt, DocumentTxt);
        if (Header."Period Start" <> 0D) and (Header."Period End" <> 0D) and (Header."Period End" < Header."Period Start") then
            Add(Issues, 'IBG-14', PeriodOrderErr, 0, DocumentTxt);
        if Header.HasFlag(6) then
            if Header."Principal ID" = '' then
                AddRequired(Issues, 'ibr-137-ae', PrincipalTxt, DocumentTxt)
            else
                if not IsTrn(Header."Principal ID") then
                    Add(Issues, 'ibr-132-ae', StrSubstNo(TrnFormatErr, PrincipalTxt), 0, DocumentTxt)
                else
                    if Header."Principal ID" = Header."Seller TRN" then
                        Add(Issues, 'ibr-176-ae', PrincipalSameErr, 0, DocumentTxt);
        if Header.HasFlag(7) then
            if (Header."Delivery Street" = '') or (Header."Delivery City" = '') or (Header."Delivery Subdivision" = '') then
                AddRequired(Issues, 'ibr-142-ae', EcommerceDeliveryTxt, DocumentTxt);
    end;

    local procedure CheckSeller(var Header: Record "CIT UAE Doc. Header"; var Issues: Record "CIT UAE Validation Issue")
    begin
        if Header."Seller Name" = '' then
            AddRequired(Issues, 'IBT-027', SellerNameTxt, CompanyTxt);
        if not IsTin(Header."Seller TIN") then
            Add(Issues, 'IBT-034', StrSubstNo(TinFormatErr, SellerTinTxt), 0, SetupTxt);
        if not IsTrn(Header."Seller TRN") then
            Add(Issues, 'ibr-132-ae', StrSubstNo(TrnFormatErr, SellerTrnTxt), 0, CompanyTxt);
        if Header."Seller Legal Reg. ID" = '' then
            AddRequired(Issues, 'ibr-150-ae', SellerLegalIdTxt, SetupTxt);
        if Header."Seller Legal Reg. Type" = Header."Seller Legal Reg. Type"::" " then
            AddRequired(Issues, 'ibr-181-ae', SellerLegalTypeTxt, SetupTxt);
        if (Header."Seller Legal Reg. Type" in [Header."Seller Legal Reg. Type"::TL, Header."Seller Legal Reg. Type"::PAS]) and (Header."Seller Legal Reg. Authority" = '') then
            Add(Issues, 'ibr-172-ae', StrSubstNo(LegalAuthorityErr, SellerTxt), 0, SetupTxt);
        if Header."Seller Street" = '' then
            AddRequired(Issues, 'ibr-143-ae', SellerStreetTxt, CompanyTxt);
        if Header."Seller City" = '' then
            AddRequired(Issues, 'ibr-143-ae', SellerCityTxt, CompanyTxt);
        if not IsEmirate(Header."Seller Subdivision") then
            Add(Issues, 'ibr-128-ae', StrSubstNo(EmirateErr, SellerEmirateTxt), 0, SetupTxt);
    end;

    local procedure CheckBuyer(var Header: Record "CIT UAE Doc. Header"; var Issues: Record "CIT UAE Validation Issue")
    begin
        if Header."Buyer Status" = Header."Buyer Status"::Consumer then begin
            Add(Issues, 'Scope', ConsumerErr, 0, CustomerTxt);
            exit;
        end;
        if Header."Buyer Name" = '' then
            AddRequired(Issues, 'IBT-044', BuyerNameTxt, DocumentTxt);
        if (Header."Buyer Status" = Header."Buyer Status"::Participant) and not IsTin(Header."Buyer Endpoint") then
            Add(Issues, 'IBT-049', StrSubstNo(TinFormatErr, BuyerTinTxt), 0, CustomerTxt);
        if (Header."Buyer Status" = Header."Buyer Status"::"Export No Peppol ID") and not Header.IsExport() then
            Add(Issues, 'BTAE-02', ExportFlagErr, 0, DocumentTxt);
        if (Header."Buyer TRN" <> '') and (Header."Buyer Country" = 'AE') and not IsTrn(Header."Buyer TRN") then
            Add(Issues, 'ibr-132-ae', StrSubstNo(TrnFormatErr, BuyerTrnTxt), 0, DocumentTxt);

        // ibr-149-ae: a participant buyer (TIN starting 1) needs its legal registration ID.
        if Header."Buyer Status" = Header."Buyer Status"::Participant then
            if Header."Buyer Legal Reg. ID" = '' then
                AddRequired(Issues, 'ibr-149-ae', BuyerLegalIdTxt, CustomerTxt);
        // ibr-135-ae: outside exports, the buyer needs a TRN or a legal registration ID.
        if not Header.IsExport() and (Header."Buyer TRN" = '') and (Header."Buyer Legal Reg. ID" = '') then
            AddRequired(Issues, 'ibr-135-ae', BuyerIdOrTrnTxt, CustomerTxt);
        if (Header."Buyer Legal Reg. ID" <> '') and (Header."Buyer Legal Reg. Type" = Header."Buyer Legal Reg. Type"::" ") then
            AddRequired(Issues, 'ibr-180-ae', BuyerLegalTypeTxt, CustomerTxt);
        if (Header."Buyer Legal Reg. ID" <> '') and (Header."Buyer Legal Reg. Type" in [Header."Buyer Legal Reg. Type"::TL, Header."Buyer Legal Reg. Type"::PAS]) and (Header."Buyer Legal Reg. Authority" = '') then
            Add(Issues, 'ibr-101-ae', StrSubstNo(LegalAuthorityErr, BuyerTxt), 0, CustomerTxt);

        if Header."Buyer Street" = '' then
            AddRequired(Issues, 'ibr-144-ae', BuyerStreetTxt, DocumentTxt);
        if Header."Buyer City" = '' then
            AddRequired(Issues, 'ibr-144-ae', BuyerCityTxt, DocumentTxt);
        if Header."Buyer Country" = 'AE' then begin
            if not IsEmirate(Header."Buyer Subdivision") then
                Add(Issues, 'ibr-128-ae', StrSubstNo(EmirateErr, BuyerEmirateTxt), 0, CustomerTxt);
        end else
            if Header."Buyer Subdivision" = '' then
                AddRequired(Issues, 'ibr-144-ae', BuyerSubdivisionTxt, DocumentTxt);
    end;

    local procedure CheckLines(var Header: Record "CIT UAE Doc. Header"; var Lines: Record "CIT UAE Doc. Line"; var Issues: Record "CIT UAE Validation Issue")
    var
        HasTaxableLine: Boolean;
        HasReverseCharge: Boolean;
    begin
        Lines.Reset();
        if not Lines.FindSet() then begin
            Add(Issues, 'IBG-25', NoLinesErr, 0, DocumentTxt);
            exit;
        end;
        repeat
            if Lines.Name = '' then
                AddLine(Issues, 'IBT-153', StrSubstNo(RequiredErr, ItemNameTxt), Lines."Line No.", DocumentTxt);
            if Lines."Unsupported VAT Type" then
                AddLine(Issues, 'ibr-139-ae', StrSubstNo(UnsupportedCategoryErr, Lines."Tax Category", Lines."VAT Setup Key"), Lines."Line No.", VatSetupTxt)
            else
                case Lines."Tax Category" of
                    '':
                        AddLine(Issues, 'ibr-145-ae', StrSubstNo(CategoryErr, Lines."VAT Setup Key"), Lines."Line No.", VatSetupTxt);
                    'S':
                        if Lines."VAT %" <= 0 then
                            AddLine(Issues, 'aligned-ibrp-s-05', StrSubstNo(StandardRateErr, Lines."VAT Setup Key"), Lines."Line No.", VatSetupTxt);
                    'Z':
                        if Lines."VAT %" <> 0 then
                            AddLine(Issues, 'aligned-ibrp-z-05', StrSubstNo(ZeroRateErr, Lines."VAT Setup Key"), Lines."Line No.", VatSetupTxt);
                    'E':
                        if not IsExemptionCode(Lines."Exemption Code") then
                            AddLine(Issues, 'ibr-167-ae', StrSubstNo(ExemptionErr, Lines."VAT Setup Key"), Lines."Line No.", VatSetupTxt);
                    'O':
                        ;
                    'AE':
                        begin
                            HasReverseCharge := true;
                            if not IsRcmGoodsType(Lines."RCM Goods Type") then
                                AddLine(Issues, 'ibr-166-ae', StrSubstNo(RcmGoodsErr, Lines."VAT Setup Key"), Lines."Line No.", VatSetupTxt);
                            if Lines.GTIN = '' then
                                AddLine(Issues, 'ibr-174-ae', GtinErr, Lines."Line No.", ItemTxt);
                        end;
                    else
                        AddLine(Issues, 'ibr-139-ae', StrSubstNo(UnsupportedCategoryErr, Lines."Tax Category", Lines."VAT Setup Key"), Lines."Line No.", VatSetupTxt);
                end;
            if not (Lines."Tax Category" in ['E', 'O']) then
                HasTaxableLine := true;
            if (Lines."Item Type" in [Lines."Item Type"::G, Lines."Item Type"::B]) and (Lines."HS Code" = '') then
                AddLine(Issues, 'ibr-184-ae', HsCodeErr, Lines."Line No.", ItemTxt);
            if (Lines."Item Type" in [Lines."Item Type"::S, Lines."Item Type"::B]) and (Lines."Service Accounting Code" = '') then
                AddLine(Issues, 'ibr-185-ae', SacErr, Lines."Line No.", ItemTxt);
        until Lines.Next() = 0;
        if not HasTaxableLine then
            Add(Issues, 'ibr-151-ae', OnlyExemptErr, 0, DocumentTxt);
        if HasReverseCharge and (Header."Buyer TRN" = '') then
            Add(Issues, 'ibr-103-ae', ReverseChargeBuyerTrnErr, 0, CustomerTxt);
    end;

    local procedure CheckFlagSupported(var Issues: Record "CIT UAE Validation Issue"; Flags: Text; Position: Integer; FlagName: Text)
    begin
        if CopyStr(Flags, Position, 1) = '1' then
            Add(Issues, 'BTAE-02', StrSubstNo(UnsupportedFlagErr, FlagName), 0, DocumentTxt);
    end;

    procedure IsTin(Value: Text): Boolean
    begin
        exit((StrLen(Value) = 10) and (CopyStr(Value, 1, 1) = '1') and (DelChr(Value, '=', '0123456789') = ''));
    end;

    procedure IsTrn(Value: Text): Boolean
    begin
        exit((StrLen(Value) = 15) and (CopyStr(Value, 1, 1) = '1') and (CopyStr(Value, 14, 2) = '03') and (DelChr(Value, '=', '0123456789') = ''));
    end;

    procedure IsEmirate(Value: Text): Boolean
    begin
        exit(Value in ['AUH', 'DXB', 'SHJ', 'UAQ', 'FUJ', 'AJM', 'RAK']);
    end;

    procedure IsCreditReason(Value: Text): Boolean
    begin
        exit(Value in ['DL8.61.1.A', 'DL8.61.1.B', 'DL8.61.1.C', 'DL8.61.1.D', 'DL8.61.1.E', 'VD']);
    end;

    procedure IsRcmGoodsType(Value: Text): Boolean
    begin
        exit(Value in ['DL8.48.8.1', 'DL8.48.8.2', 'DL8.48.3.1', 'DL8.48.3.2', 'DL8.48.3.3']);
    end;

    procedure IsExemptionCode(Value: Text): Boolean
    begin
        exit(Value in ['DL8.46.1', 'DL8.46.2', 'DL8.46.3', 'DL8.46.4']);
    end;

    /// <summary>One-line summary of the findings, for an error during posting.</summary>
    procedure Summary(var Issues: Record "CIT UAE Validation Issue"): Text
    var
        SummaryTxt: Label 'UAE e-invoice check failed: %1 (%2). %3 more issue(s). Use "Check UAE e-invoice" on the document to see all.', Comment = '%1 = first message, %2 = field reference, %3 = count';
        SingleTxt: Label 'UAE e-invoice check failed: %1 (%2).', Comment = '%1 = message, %2 = field reference';
    begin
        Issues.Reset();
        if not Issues.FindFirst() then
            exit('');
        if Issues.Count() = 1 then
            exit(StrSubstNo(SingleTxt, Issues.Message, Issues."Field Reference"));
        exit(StrSubstNo(SummaryTxt, Issues.Message, Issues."Field Reference", Issues.Count() - 1));
    end;

    local procedure AddRequired(var Issues: Record "CIT UAE Validation Issue"; FieldReference: Code[30]; FieldDescription: Text; FixIn: Text)
    begin
        Add(Issues, FieldReference, StrSubstNo(RequiredErr, FieldDescription), 0, FixIn);
    end;

    local procedure AddLine(var Issues: Record "CIT UAE Validation Issue"; FieldReference: Code[30]; Message: Text; LineNo: Integer; FixIn: Text)
    begin
        Add(Issues, FieldReference, Message, LineNo, FixIn);
    end;

    local procedure Add(var Issues: Record "CIT UAE Validation Issue"; FieldReference: Code[30]; Message: Text; LineNo: Integer; FixIn: Text)
    begin
        NextEntryNo += 1;
        Issues.Init();
        Issues."Entry No." := NextEntryNo;
        Issues."Field Reference" := FieldReference;
        Issues.Message := CopyStr(Message, 1, MaxStrLen(Issues.Message));
        Issues."Line No." := LineNo;
        Issues."Fix In" := CopyStr(FixIn, 1, MaxStrLen(Issues."Fix In"));
        Issues.Insert();
    end;
}
