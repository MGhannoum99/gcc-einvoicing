namespace CloudIT.EInvoicing.UAE;

using Microsoft.Finance.Currency;
using Microsoft.Finance.GeneralLedger.Setup;
using Microsoft.Finance.VAT.Setup;
using Microsoft.Foundation.Address;
using Microsoft.Foundation.Company;
using Microsoft.Foundation.UOM;
using Microsoft.Inventory.Item;
using Microsoft.Sales.Customer;
using Microsoft.Sales.Document;
using Microsoft.Sales.History;

/// <summary>
/// Maps Business Central sales documents to the PINT AE buffer. Posted invoices and credit
/// memos are what gets sent; unposted documents are mapped the same way for the readiness check.
/// </summary>
codeunit 70827775 "CIS UAE Mapping"
{
    Access = Public;

    var
        ExportTxt: Label '00000001', Locked = true;
        NoFlagsTxt: Label '00000000', Locked = true;
        NotOnboardedEndpointTxt: Label '9900000098', Locked = true;
        ExportEndpointTxt: Label '9900000099', Locked = true;
        AedTxt: Label 'AED', Locked = true;

    procedure FromSalesInvoice(SalesInvoiceHeader: Record "Sales Invoice Header"; var Header: Record "CIS UAE Doc. Header"; var Lines: Record "CIS UAE Doc. Line")
    var
        SalesInvoiceLine: Record "Sales Invoice Line";
    begin
        InitHeader(Header, SalesInvoiceHeader."No.", '380', SalesInvoiceHeader."Posting Date", SalesInvoiceHeader."Currency Code", SalesInvoiceHeader."Currency Factor");
        Header."Due Date" := SalesInvoiceHeader."Due Date";
        Header."Transaction Type" := SalesInvoiceHeader."CIS UAE Transaction Type";
        Header."Buyer Reference" := CopyStr(SalesInvoiceHeader."External Document No.", 1, MaxStrLen(Header."Buyer Reference"));
        SetBuyer(Header, SalesInvoiceHeader."Bill-to Customer No.", SalesInvoiceHeader."Bill-to Name", SalesInvoiceHeader."Bill-to Address", SalesInvoiceHeader."Bill-to City",
            SalesInvoiceHeader."Bill-to Post Code", SalesInvoiceHeader."Bill-to County", SalesInvoiceHeader."Bill-to Country/Region Code", SalesInvoiceHeader."VAT Registration No.");
        SetDelivery(Header, SalesInvoiceHeader."Ship-to Address", SalesInvoiceHeader."Ship-to City", SalesInvoiceHeader."Ship-to County", SalesInvoiceHeader."Ship-to Country/Region Code");
        SetSpecialSupply(Header, SalesInvoiceHeader."CIS UAE Period Start", SalesInvoiceHeader."CIS UAE Period End", SalesInvoiceHeader."CIS UAE Principal TRN", SalesInvoiceHeader."CIS UAE Beneficiary ID");
        Header.Insert();

        SalesInvoiceLine.SetRange("Document No.", SalesInvoiceHeader."No.");
        SalesInvoiceLine.SetFilter(Quantity, '<>0');
        if SalesInvoiceLine.FindSet() then
            repeat
                AddLine(Lines, SalesInvoiceLine."Line No.", SalesInvoiceLine.Type = SalesInvoiceLine.Type::Item, SalesInvoiceLine."No.", SalesInvoiceLine.Description, SalesInvoiceLine."Description 2",
                    SalesInvoiceLine.Quantity, SalesInvoiceLine."Unit of Measure Code", SalesInvoiceLine."Unit Price", SalesInvoiceHeader."Prices Including VAT",
                    SalesInvoiceLine.Amount, SalesInvoiceLine."Amount Including VAT", SalesInvoiceLine."VAT %", SalesInvoiceLine."VAT Bus. Posting Group", SalesInvoiceLine."VAT Prod. Posting Group");
            until SalesInvoiceLine.Next() = 0;
        ApplyMarginScheme(Header, Lines);
        ApplyDocumentType(Header, Lines);
    end;

    procedure FromSalesCrMemo(SalesCrMemoHeader: Record "Sales Cr.Memo Header"; var Header: Record "CIS UAE Doc. Header"; var Lines: Record "CIS UAE Doc. Line")
    var
        SalesCrMemoLine: Record "Sales Cr.Memo Line";
    begin
        InitHeader(Header, SalesCrMemoHeader."No.", '381', SalesCrMemoHeader."Posting Date", SalesCrMemoHeader."Currency Code", SalesCrMemoHeader."Currency Factor");
        Header."Transaction Type" := SalesCrMemoHeader."CIS UAE Transaction Type";
        Header."Credit Reason" := SalesCrMemoHeader."CIS UAE Credit Reason";
        Header."Buyer Reference" := CopyStr(SalesCrMemoHeader."External Document No.", 1, MaxStrLen(Header."Buyer Reference"));
        SetBillingReference(Header, SalesCrMemoHeader."Applies-to Doc. No.", SalesCrMemoHeader."CIS UAE Orig. Invoice No.");
        SetBuyer(Header, SalesCrMemoHeader."Bill-to Customer No.", SalesCrMemoHeader."Bill-to Name", SalesCrMemoHeader."Bill-to Address", SalesCrMemoHeader."Bill-to City",
            SalesCrMemoHeader."Bill-to Post Code", SalesCrMemoHeader."Bill-to County", SalesCrMemoHeader."Bill-to Country/Region Code", SalesCrMemoHeader."VAT Registration No.");
        SetDelivery(Header, SalesCrMemoHeader."Ship-to Address", SalesCrMemoHeader."Ship-to City", SalesCrMemoHeader."Ship-to County", SalesCrMemoHeader."Ship-to Country/Region Code");
        SetSpecialSupply(Header, SalesCrMemoHeader."CIS UAE Period Start", SalesCrMemoHeader."CIS UAE Period End", SalesCrMemoHeader."CIS UAE Principal TRN", SalesCrMemoHeader."CIS UAE Beneficiary ID");
        Header.Insert();

        SalesCrMemoLine.SetRange("Document No.", SalesCrMemoHeader."No.");
        SalesCrMemoLine.SetFilter(Quantity, '<>0');
        if SalesCrMemoLine.FindSet() then
            repeat
                AddLine(Lines, SalesCrMemoLine."Line No.", SalesCrMemoLine.Type = SalesCrMemoLine.Type::Item, SalesCrMemoLine."No.", SalesCrMemoLine.Description, SalesCrMemoLine."Description 2",
                    SalesCrMemoLine.Quantity, SalesCrMemoLine."Unit of Measure Code", SalesCrMemoLine."Unit Price", SalesCrMemoHeader."Prices Including VAT",
                    SalesCrMemoLine.Amount, SalesCrMemoLine."Amount Including VAT", SalesCrMemoLine."VAT %", SalesCrMemoLine."VAT Bus. Posting Group", SalesCrMemoLine."VAT Prod. Posting Group");
            until SalesCrMemoLine.Next() = 0;
        ApplyMarginScheme(Header, Lines);
        ApplyDocumentType(Header, Lines);
    end;

    /// <summary>Maps an unposted sales document, for the readiness check before posting. Amounts are as on the lines now.</summary>
    procedure FromSalesHeader(SalesHeader: Record "Sales Header"; var Header: Record "CIS UAE Doc. Header"; var Lines: Record "CIS UAE Doc. Line")
    var
        SalesLine: Record "Sales Line";
        TypeCode: Code[3];
    begin
        if SalesHeader."Document Type" in [SalesHeader."Document Type"::"Credit Memo", SalesHeader."Document Type"::"Return Order"] then
            TypeCode := '381'
        else
            TypeCode := '380';
        InitHeader(Header, SalesHeader."No.", TypeCode, SalesHeader."Posting Date", SalesHeader."Currency Code", SalesHeader."Currency Factor");
        Header."Source Is Draft" := true;
        Header."Due Date" := SalesHeader."Due Date";
        Header."Transaction Type" := SalesHeader."CIS UAE Transaction Type";
        Header."Credit Reason" := SalesHeader."CIS UAE Credit Reason";
        Header."Buyer Reference" := CopyStr(SalesHeader."External Document No.", 1, MaxStrLen(Header."Buyer Reference"));
        if Header.IsCreditNote() then
            SetBillingReference(Header, SalesHeader."Applies-to Doc. No.", SalesHeader."CIS UAE Orig. Invoice No.");
        SetBuyer(Header, SalesHeader."Bill-to Customer No.", SalesHeader."Bill-to Name", SalesHeader."Bill-to Address", SalesHeader."Bill-to City",
            SalesHeader."Bill-to Post Code", SalesHeader."Bill-to County", SalesHeader."Bill-to Country/Region Code", SalesHeader."VAT Registration No.");
        SetDelivery(Header, SalesHeader."Ship-to Address", SalesHeader."Ship-to City", SalesHeader."Ship-to County", SalesHeader."Ship-to Country/Region Code");
        SetSpecialSupply(Header, SalesHeader."CIS UAE Period Start", SalesHeader."CIS UAE Period End", SalesHeader."CIS UAE Principal TRN", SalesHeader."CIS UAE Beneficiary ID");
        Header.Insert();

        SalesLine.SetRange("Document Type", SalesHeader."Document Type");
        SalesLine.SetRange("Document No.", SalesHeader."No.");
        SalesLine.SetFilter(Quantity, '<>0');
        if SalesLine.FindSet() then
            repeat
                AddLine(Lines, SalesLine."Line No.", SalesLine.Type = SalesLine.Type::Item, SalesLine."No.", SalesLine.Description, SalesLine."Description 2",
                    SalesLine.Quantity, SalesLine."Unit of Measure Code", SalesLine."Unit Price", SalesHeader."Prices Including VAT",
                    SalesLine.Amount, SalesLine."Amount Including VAT", SalesLine."VAT %", SalesLine."VAT Bus. Posting Group", SalesLine."VAT Prod. Posting Group");
            until SalesLine.Next() = 0;
        ApplyMarginScheme(Header, Lines);
        ApplyDocumentType(Header, Lines);
    end;

    local procedure InitHeader(var Header: Record "CIS UAE Doc. Header"; DocumentNo: Code[20]; TypeCode: Code[3]; IssueDate: Date; CurrencyCode: Code[10]; CurrencyFactor: Decimal)
    var
        GeneralLedgerSetup: Record "General Ledger Setup";
        CompanyInformation: Record "Company Information";
        Setup: Record "CIS UAE Setup";
    begin
        GeneralLedgerSetup.Get();
        CompanyInformation.Get();
        Setup.GetRecordOnce();

        Header.Init();
        Header."Document No." := DocumentNo;
        Header."Document UUID" := CreateGuid();
        Header."Type Code" := TypeCode;
        Header."Issue Date" := IssueDate;
        Header."LCY Code" := GeneralLedgerSetup."LCY Code";
        SetCurrency(Header, GeneralLedgerSetup."LCY Code", CurrencyCode, CurrencyFactor, IssueDate);
        Header."Payment Means Code" := Setup."Payment Means Code";
        Header."Payee IBAN" := CopyStr(DelChr(CompanyInformation.IBAN, '=', ' '), 1, MaxStrLen(Header."Payee IBAN"));

        Header."Seller Name" := CompanyInformation.Name;
        Header."Seller TIN" := Setup."Seller TIN";
        Header."Seller TRN" := CopyStr(DelChr(CompanyInformation."VAT Registration No.", '=', ' '), 1, MaxStrLen(Header."Seller TRN"));
        Header."Seller Legal Reg. Type" := Setup."Seller Legal Reg. Type";
        Header."Seller Legal Reg. ID" := Setup."Seller Legal Reg. ID";
        Header."Seller Legal Reg. Authority" := Setup."Seller Legal Reg. Authority";
        Header."Seller Street" := CompanyInformation.Address;
        Header."Seller City" := CompanyInformation.City;
        Header."Seller Subdivision" := Setup."Seller Emirate";
        Header."Seller Country" := IsoCountry(CompanyInformation."Country/Region Code");
    end;

    /// <summary>
    /// Document currency (ISO code) and BTAE-04, the AED value of one unit of it. Currency Factor is
    /// document currency per LCY. When the local currency is not AED, the AED rate comes from the
    /// exchange rates of the currency whose code or ISO code is AED.
    /// </summary>
    local procedure SetCurrency(var Header: Record "CIS UAE Doc. Header"; LcyCode: Code[10]; CurrencyCode: Code[10]; CurrencyFactor: Decimal; RateDate: Date)
    var
        CurrencyExchangeRate: Record "Currency Exchange Rate";
        LcyIsAed: Boolean;
        DocIsLcy: Boolean;
        AedCode: Code[10];
        AedPerLcy: Decimal;
    begin
        LcyIsAed := IsoCurrency(LcyCode) = AedTxt;
        DocIsLcy := (CurrencyCode = '') or (CurrencyCode = LcyCode) or (CurrencyFactor = 0);
        if DocIsLcy then
            Header."Currency Code" := IsoCurrency(LcyCode)
        else
            Header."Currency Code" := IsoCurrency(CurrencyCode);

        if Header."Currency Code" = AedTxt then begin
            Header."AED Rate" := 1;
            exit;
        end;
        if LcyIsAed then begin
            Header."AED Rate" := Round(1 / CurrencyFactor, 0.000001);
            exit;
        end;
        // Local currency is not AED: AED per LCY from the AED exchange rates.
        Header."AED Rate" := 0;
        AedCode := FindAedCurrency();
        if AedCode = '' then
            exit;
        if RateDate = 0D then
            RateDate := WorkDate();
        // ExchangeRate stops with an error when no rate exists; the validator reports a missing rate instead.
        CurrencyExchangeRate.SetRange("Currency Code", AedCode);
        CurrencyExchangeRate.SetRange("Starting Date", 0D, RateDate);
        if CurrencyExchangeRate.IsEmpty() then
            exit;
        AedPerLcy := CurrencyExchangeRate.ExchangeRate(RateDate, AedCode);
        if AedPerLcy = 0 then
            exit;
        if DocIsLcy then
            Header."AED Rate" := Round(AedPerLcy, 0.000001)
        else
            Header."AED Rate" := Round(AedPerLcy / CurrencyFactor, 0.000001);
    end;

    local procedure FindAedCurrency(): Code[10]
    var
        Currency: Record Currency;
        CurrencyExchangeRate: Record "Currency Exchange Rate";
    begin
        if Currency.Get(AedTxt) then
            exit(Currency.Code);
        Currency.SetRange("ISO Code", AedTxt);
        if Currency.FindFirst() then
            exit(Currency.Code);
        CurrencyExchangeRate.SetRange("Currency Code", AedTxt);
        if not CurrencyExchangeRate.IsEmpty() then
            exit(AedTxt);
        exit('');
    end;

    local procedure IsoCurrency(CurrencyCode: Code[10]): Code[3]
    var
        Currency: Record Currency;
    begin
        if CurrencyCode <> '' then
            if Currency.Get(CurrencyCode) then
                if Currency."ISO Code" <> '' then
                    exit(CopyStr(Currency."ISO Code", 1, 3));
        exit(CopyStr(CurrencyCode, 1, 3));
    end;

    local procedure SetBuyer(var Header: Record "CIS UAE Doc. Header"; CustomerNo: Code[20]; Name: Text[100]; Street: Text[100]; City: Text[30]; PostCode: Code[20]; County: Text[30]; CountryCode: Code[10]; VatRegistrationNo: Text[20])
    var
        Customer: Record Customer;
    begin
        Header."Buyer No." := CustomerNo;
        Header."Buyer Name" := Name;
        Header."Buyer Street" := Street;
        Header."Buyer City" := City;
        Header."Buyer Post Code" := PostCode;
        Header."Buyer Country" := IsoCountry(CountryCode);
        Header."Buyer TRN" := CopyStr(DelChr(VatRegistrationNo, '=', ' '), 1, MaxStrLen(Header."Buyer TRN"));
        Header."Buyer Subdivision" := CopyStr(County, 1, MaxStrLen(Header."Buyer Subdivision"));
        if Header."Transaction Type" = '' then
            Header."Transaction Type" := NoFlagsTxt;
        if not Customer.Get(CustomerNo) then
            exit;

        Header."Buyer Status" := Customer."CIS UAE Buyer Status";
        Header."Buyer Legal Reg. Type" := Customer."CIS UAE Legal Reg. Type";
        Header."Buyer Legal Reg. ID" := Customer."CIS UAE Legal Reg. ID";
        Header."Buyer Legal Reg. Authority" := Customer."CIS UAE Legal Reg. Authority";
        if Header."Buyer Country" = 'AE' then
            Header."Buyer Subdivision" := Customer."CIS UAE Emirate";
        case Customer."CIS UAE Buyer Status" of
            Customer."CIS UAE Buyer Status"::Participant:
                Header."Buyer Endpoint" := Customer."CIS UAE TIN";
            Customer."CIS UAE Buyer Status"::"Not Onboarded":
                Header."Buyer Endpoint" := NotOnboardedEndpointTxt;
            Customer."CIS UAE Buyer Status"::"Export No Peppol ID":
                begin
                    Header."Buyer Endpoint" := ExportEndpointTxt;
                    if Header."Transaction Type" = NoFlagsTxt then
                        Header."Transaction Type" := ExportTxt;
                end;
        end;
    end;

    local procedure SetDelivery(var Header: Record "CIS UAE Doc. Header"; Street: Text[100]; City: Text[30]; County: Text[30]; CountryCode: Code[10])
    begin
        if Street = '' then begin
            // No ship-to address on the document: the goods go to the billing address.
            Header."Delivery Street" := Header."Buyer Street";
            Header."Delivery City" := Header."Buyer City";
            Header."Delivery Subdivision" := Header."Buyer Subdivision";
            Header."Delivery Country" := Header."Buyer Country";
            exit;
        end;
        Header."Delivery Street" := Street;
        Header."Delivery City" := City;
        Header."Delivery Subdivision" := CopyStr(County, 1, MaxStrLen(Header."Delivery Subdivision"));
        Header."Delivery Country" := IsoCountry(CountryCode);
    end;

    local procedure SetSpecialSupply(var Header: Record "CIS UAE Doc. Header"; PeriodStart: Date; PeriodEnd: Date; PrincipalTrn: Text[20]; BeneficiaryId: Text[50])
    begin
        Header."Period Start" := PeriodStart;
        Header."Period End" := PeriodEnd;
        Header."Principal ID" := CopyStr(DelChr(PrincipalTrn, '=', ' '), 1, MaxStrLen(Header."Principal ID"));
        Header."Beneficiary ID" := BeneficiaryId;
    end;

    local procedure SetBillingReference(var Header: Record "CIS UAE Doc. Header"; AppliesToDocNo: Code[20]; OriginalInvoiceNo: Code[20])
    var
        SalesInvoiceHeader: Record "Sales Invoice Header";
    begin
        Header."Billing Reference No." := AppliesToDocNo;
        if Header."Billing Reference No." = '' then
            Header."Billing Reference No." := OriginalInvoiceNo;
        if Header."Billing Reference No." <> '' then
            if SalesInvoiceHeader.Get(Header."Billing Reference No.") then
                Header."Billing Reference Date" := SalesInvoiceHeader."Posting Date";
    end;

    local procedure AddLine(var Lines: Record "CIS UAE Doc. Line"; LineNo: Integer; IsItem: Boolean; ItemNo: Code[20]; Description: Text[100]; Description2: Text[50]; Quantity: Decimal; UnitOfMeasureCode: Code[10]; UnitPrice: Decimal; PricesIncludingVat: Boolean; Amount: Decimal; AmountIncludingVat: Decimal; VATPercent: Decimal; VATBusPostingGroup: Code[20]; VATProdPostingGroup: Code[20])
    var
        VATPostingSetup: Record "VAT Posting Setup";
        Item: Record Item;
        IsReverseCharge: Boolean;
    begin
        Lines.Init();
        Lines."Line No." := LineNo;
        Lines.Name := Description;
        Lines.Description := CopyStr(DelChr(Description + ' ' + Description2, '>', ' '), 1, MaxStrLen(Lines.Description));
        Lines.Quantity := Quantity;
        Lines."Unit Code" := UnitCode(UnitOfMeasureCode);
        IsReverseCharge := false;
        if VATPostingSetup.Get(VATBusPostingGroup, VATProdPostingGroup) then
            IsReverseCharge := VATPostingSetup."VAT Calculation Type" = VATPostingSetup."VAT Calculation Type"::"Reverse Charge VAT";
        // Reverse charge lines carry no VAT, so their price never includes any.
        if PricesIncludingVat and (VATPercent <> 0) and not IsReverseCharge then
            Lines."Unit Price" := Round(UnitPrice / (1 + VATPercent / 100), 0.00001)
        else
            Lines."Unit Price" := UnitPrice;
        Lines."Line Amount" := Amount;
        Lines."VAT Amount" := AmountIncludingVat - Amount;
        if IsReverseCharge then
            Lines."VAT Amount" := 0;
        Lines."VAT %" := VATPercent;
        Lines."VAT Setup Key" := CopyStr(VATBusPostingGroup + ' / ' + VATProdPostingGroup, 1, MaxStrLen(Lines."VAT Setup Key"));
        if VATPostingSetup.Get(VATBusPostingGroup, VATProdPostingGroup) then begin
            Lines."Tax Category" := VATPostingSetup."CIS UAE Tax Category";
            Lines."Exemption Code" := VATPostingSetup."CIS UAE Exemption Code";
            Lines."Exemption Reason" := VATPostingSetup."CIS UAE Exemption Reason";
            Lines."RCM Goods Type" := VATPostingSetup."CIS UAE RCM Goods Type";
            Lines."Unsupported VAT Type" := VATPostingSetup."VAT Calculation Type" = VATPostingSetup."VAT Calculation Type"::"Sales Tax";
        end;
        if (Lines."Tax Category" = '') and IsReverseCharge then
            Lines."Tax Category" := 'AE';
        if (Lines."Tax Category" = '') and (VATPercent > 0) then
            Lines."Tax Category" := 'S';
        if IsItem then
            if Item.Get(ItemNo) then begin
                Lines."Item Type" := Item."CIS UAE Item Type";
                Lines."HS Code" := Item."CIS UAE HS Code";
                Lines."Service Accounting Code" := Item."CIS UAE Service Acc. Code";
                Lines.GTIN := Item.GTIN;
            end;
        Lines.Insert();
    end;

    /// <summary>
    /// Profit margin scheme (transaction flag 3, or VAT posting setup category N): the invoice shows
    /// no VAT, because VAT is due on the margin only and the buyer cannot recover it. Each line goes
    /// out as category N with the full amount charged as its taxable amount, zero VAT, and the VAT
    /// rate of the margin (ibr-111-ae: above zero, 5 when the posting setup has none).
    /// </summary>
    local procedure ApplyMarginScheme(var Header: Record "CIS UAE Doc. Header"; var Lines: Record "CIS UAE Doc. Line")
    var
        GrossAmount: Decimal;
    begin
        Lines.Reset();
        if not Lines.FindSet() then
            exit;
        repeat
            if Header.HasFlag(3) or (Lines."Tax Category" = 'N') then begin
                GrossAmount := Lines."Line Amount" + Lines."VAT Amount";
                if (Lines."VAT Amount" <> 0) and (Lines."Line Amount" <> 0) then
                    Lines."Unit Price" := Round(Lines."Unit Price" * GrossAmount / Lines."Line Amount", 0.00001);
                Lines."Line Amount" := GrossAmount;
                Lines."VAT Amount" := 0;
                Lines."Tax Category" := 'N';
                if Lines."VAT %" <= 0 then
                    Lines."VAT %" := StandardVatRate();
                Lines."Exemption Code" := '';
                Lines."Exemption Reason" := '';
                Lines.Modify();
            end;
        until Lines.Next() = 0;
    end;

    /// <summary>
    /// Guidelines v2.1 section 18.3.1: an invoice made up only of exempt (E) and out-of-scope (O) supplies
    /// is a commercial invoice, type 480; its credit note is type 81. ibr-151-ae rejects 380 and 381 for them.
    /// Deemed supply, margin scheme and summary invoices stay tax invoices (ibr-157-ae).
    /// </summary>
    local procedure ApplyDocumentType(var Header: Record "CIS UAE Doc. Header"; var Lines: Record "CIS UAE Doc. Line")
    begin
        if Header.HasFlag(2) or Header.HasFlag(3) or Header.HasFlag(4) then
            exit;
        Lines.Reset();
        if Lines.IsEmpty() then
            exit;
        Lines.SetFilter("Tax Category", '<>E&<>O');
        if not Lines.IsEmpty() then begin
            Lines.Reset();
            exit;
        end;
        Lines.Reset();
        if Header.IsCreditNote() then
            Header."Type Code" := '81'
        else
            Header."Type Code" := '480';
        Header.Modify();
    end;

    local procedure StandardVatRate(): Decimal
    begin
        // UAE standard VAT rate (Federal Decree-Law No. 8 of 2017, Article 3).
        exit(5);
    end;

    local procedure UnitCode(UnitOfMeasureCode: Code[10]): Code[10]
    var
        UnitOfMeasure: Record "Unit of Measure";
    begin
        if UnitOfMeasure.Get(UnitOfMeasureCode) then
            if UnitOfMeasure."International Standard Code" <> '' then
                exit(UnitOfMeasure."International Standard Code");
        // H87 = piece (UN/ECE Recommendation 20).
        exit('H87');
    end;

    local procedure IsoCountry(CountryCode: Code[10]): Code[2]
    var
        CountryRegion: Record "Country/Region";
        CompanyInformation: Record "Company Information";
    begin
        if CountryCode = '' then begin
            CompanyInformation.Get();
            CountryCode := CompanyInformation."Country/Region Code";
        end;
        if CountryCode = '' then
            exit('AE');
        if CountryRegion.Get(CountryCode) then
            if CountryRegion."ISO Code" <> '' then
                exit(CopyStr(CountryRegion."ISO Code", 1, 2));
        exit(CopyStr(CountryCode, 1, 2));
    end;
}
