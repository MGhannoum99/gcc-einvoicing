namespace CloudIT.EInvoicing.KSA;

using Microsoft.Foundation.Company;
using Microsoft.Finance.GeneralLedger.Setup;
using Microsoft.Finance.VAT.Setup;
using Microsoft.Foundation.UOM;
using Microsoft.Sales.Customer;
using Microsoft.Sales.History;

/// <summary>Maps posted Business Central sales documents to the ZATCA document buffer.</summary>
codeunit 70100015 "CIT ZATCA Mapping"
{
    Access = Public;

    procedure FromSalesInvoice(SalesInvoiceHeader: Record "Sales Invoice Header"; var Header: Record "CIT ZATCA Doc. Header"; var Lines: Record "CIT ZATCA Doc. Line")
    var
        SalesInvoiceLine: Record "Sales Invoice Line";
    begin
        InitHeader(Header, SalesInvoiceHeader."No.", InvoiceTypeCode(SalesInvoiceHeader), SalesInvoiceHeader."Posting Date", SalesInvoiceHeader.SystemCreatedAt,
            SalesInvoiceHeader."Currency Code", SalesInvoiceHeader."Currency Factor", SalesInvoiceHeader."Bill-to Customer No.");
        Header."Buyer Name" := SalesInvoiceHeader."Bill-to Name";
        Header."Buyer Street" := SalesInvoiceHeader."Bill-to Address";
        Header."Buyer City" := SalesInvoiceHeader."Bill-to City";
        Header."Buyer Postal Code" := CopyStr(SalesInvoiceHeader."Bill-to Post Code", 1, MaxStrLen(Header."Buyer Postal Code"));
        Header."Buyer Country" := CopyStr(CountryOrDefault(SalesInvoiceHeader."Bill-to Country/Region Code"), 1, 2);
        Header."Buyer VAT No." := SalesInvoiceHeader."VAT Registration No.";
        Header."Supply Date" := SalesInvoiceHeader."Shipment Date";
        if Header."Supply Date" = 0D then
            Header."Supply Date" := SalesInvoiceHeader."Posting Date";
        if SalesInvoiceHeader."CIT ZATCA Debit Note" then begin
            Header."Billing Reference No." := SalesInvoiceHeader."CIT ZATCA Orig. Invoice No.";
            Header."Instruction Note" := SalesInvoiceHeader."CIT ZATCA Note Reason";
        end;
        Header.Insert();

        SalesInvoiceLine.SetRange("Document No.", SalesInvoiceHeader."No.");
        SalesInvoiceLine.SetFilter(Quantity, '<>0');
        if SalesInvoiceLine.FindSet() then
            repeat
                AddLine(Lines, SalesInvoiceLine."Line No.", SalesInvoiceLine.Description, SalesInvoiceLine.Quantity, SalesInvoiceLine."Unit of Measure Code",
                    SalesInvoiceLine."Unit Price", SalesInvoiceLine."Line Discount Amount" + SalesInvoiceLine."Inv. Discount Amount",
                    SalesInvoiceLine.Amount, SalesInvoiceLine."VAT %", SalesInvoiceLine."VAT Bus. Posting Group", SalesInvoiceLine."VAT Prod. Posting Group");
            until SalesInvoiceLine.Next() = 0;
    end;

    procedure FromSalesCrMemo(SalesCrMemoHeader: Record "Sales Cr.Memo Header"; var Header: Record "CIT ZATCA Doc. Header"; var Lines: Record "CIT ZATCA Doc. Line")
    var
        SalesCrMemoLine: Record "Sales Cr.Memo Line";
    begin
        InitHeader(Header, SalesCrMemoHeader."No.", '381', SalesCrMemoHeader."Posting Date", SalesCrMemoHeader.SystemCreatedAt,
            SalesCrMemoHeader."Currency Code", SalesCrMemoHeader."Currency Factor", SalesCrMemoHeader."Bill-to Customer No.");
        Header."Buyer Name" := SalesCrMemoHeader."Bill-to Name";
        Header."Buyer Street" := SalesCrMemoHeader."Bill-to Address";
        Header."Buyer City" := SalesCrMemoHeader."Bill-to City";
        Header."Buyer Postal Code" := CopyStr(SalesCrMemoHeader."Bill-to Post Code", 1, MaxStrLen(Header."Buyer Postal Code"));
        Header."Buyer Country" := CopyStr(CountryOrDefault(SalesCrMemoHeader."Bill-to Country/Region Code"), 1, 2);
        Header."Buyer VAT No." := SalesCrMemoHeader."VAT Registration No.";
        Header."Billing Reference No." := SalesCrMemoHeader."Applies-to Doc. No.";
        Header."Instruction Note" := SalesCrMemoHeader."CIT ZATCA Note Reason";
        Header.Insert();

        SalesCrMemoLine.SetRange("Document No.", SalesCrMemoHeader."No.");
        SalesCrMemoLine.SetFilter(Quantity, '<>0');
        if SalesCrMemoLine.FindSet() then
            repeat
                AddLine(Lines, SalesCrMemoLine."Line No.", SalesCrMemoLine.Description, SalesCrMemoLine.Quantity, SalesCrMemoLine."Unit of Measure Code",
                    SalesCrMemoLine."Unit Price", SalesCrMemoLine."Line Discount Amount" + SalesCrMemoLine."Inv. Discount Amount",
                    SalesCrMemoLine.Amount, SalesCrMemoLine."VAT %", SalesCrMemoLine."VAT Bus. Posting Group", SalesCrMemoLine."VAT Prod. Posting Group");
            until SalesCrMemoLine.Next() = 0;
    end;

    local procedure InitHeader(var Header: Record "CIT ZATCA Doc. Header"; DocumentNo: Code[20]; TypeCode: Code[3]; PostingDate: Date; CreatedAt: DateTime; CurrencyCode: Code[10]; CurrencyFactor: Decimal; CustomerNo: Code[20])
    var
        GeneralLedgerSetup: Record "General Ledger Setup";
        Customer: Record Customer;
    begin
        GeneralLedgerSetup.Get();
        Header.Init();
        Header."Document No." := DocumentNo;
        Header."Document UUID" := CreateGuid();
        Header."Type Code" := TypeCode;
        Header."Issue Date" := PostingDate;
        Header."Issue Time" := DT2Time(CreatedAt);
        if CurrencyCode = '' then begin
            Header."Currency Code" := CopyStr(GeneralLedgerSetup."LCY Code", 1, 3);
            Header."Currency Factor" := 0;
        end else begin
            Header."Currency Code" := CopyStr(CurrencyCode, 1, 3);
            Header."Currency Factor" := CurrencyFactor;
        end;

        SetSeller(Header);

        if Customer.Get(CustomerNo) then begin
            Header.Simplified := Customer."CIT ZATCA Simplified";
            Header."Buyer Building No." := Customer."CIT ZATCA Building No.";
            Header."Buyer Additional No." := Customer."CIT ZATCA Additional No.";
            Header."Buyer District" := Customer."CIT ZATCA District";
            Header."Buyer ID Scheme" := Customer."CIT ZATCA Buyer ID Scheme";
            Header."Buyer ID" := Customer."CIT ZATCA Buyer ID";
        end;
    end;

    /// <summary>Seller fields from ZATCA Setup and Company Information.</summary>
    procedure SetSeller(var Header: Record "CIT ZATCA Doc. Header")
    var
        CompanyInformation: Record "Company Information";
        Setup: Record "CIT ZATCA Setup";
    begin
        CompanyInformation.Get();
        Setup.GetRecordOnce();
        Header."Seller Name" := Setup."Seller Name";
        if Header."Seller Name" = '' then
            Header."Seller Name" := CompanyInformation.Name;
        Header."Seller VAT No." := CompanyInformation."VAT Registration No.";
        Header."Seller ID" := CopyStr(CompanyInformation.CITZATCASellerCrNo(), 1, MaxStrLen(Header."Seller ID"));
        Header."Seller Street" := CompanyInformation.Address;
        Header."Seller Building No." := CompanyInformation."CIT ZATCA Building No.";
        Header."Seller Additional No." := CompanyInformation."CIT ZATCA Additional No.";
        Header."Seller District" := CompanyInformation."CIT ZATCA District";
        Header."Seller City" := CompanyInformation.City;
        Header."Seller Postal Code" := CopyStr(CompanyInformation."Post Code", 1, MaxStrLen(Header."Seller Postal Code"));
    end;

    local procedure AddLine(var Lines: Record "CIT ZATCA Doc. Line"; LineNo: Integer; Description: Text; Quantity: Decimal; UnitOfMeasureCode: Code[10]; UnitPrice: Decimal; Allowance: Decimal; NetAmount: Decimal; VATPercent: Decimal; VATBusPostingGroup: Code[20]; VATProdPostingGroup: Code[20])
    var
        VATPostingSetup: Record "VAT Posting Setup";
    begin
        Lines.Init();
        Lines."Line No." := LineNo;
        Lines.Description := CopyStr(Description, 1, MaxStrLen(Lines.Description));
        Lines.Quantity := Quantity;
        Lines."Unit Code" := UnitCode(UnitOfMeasureCode);
        Lines."Unit Price" := UnitPrice;
        Lines."Line Allowance" := Allowance;
        Lines."Line Amount" := NetAmount;
        Lines."VAT %" := VATPercent;
        Lines."VAT Amount" := Round(NetAmount * VATPercent / 100, 0.01);
        if VATPostingSetup.Get(VATBusPostingGroup, VATProdPostingGroup) then begin
            Lines."VAT Category" := VATPostingSetup."CIT ZATCA VAT Category";
            Lines."Exemption Code" := VATPostingSetup."CIT ZATCA Exemption Code";
            Lines."Exemption Reason" := VATPostingSetup."CIT ZATCA Exemption Reason";
        end;
        if Lines."VAT Category" = '' then
            Lines."VAT Category" := 'S';
        Lines.Insert();
    end;

    local procedure UnitCode(UnitOfMeasureCode: Code[10]): Code[10]
    var
        UnitOfMeasure: Record "Unit of Measure";
    begin
        if UnitOfMeasure.Get(UnitOfMeasureCode) then
            if UnitOfMeasure."International Standard Code" <> '' then
                exit(UnitOfMeasure."International Standard Code");
        exit('PCE');
    end;

    local procedure CountryOrDefault(CountryCode: Code[10]): Code[10]
    begin
        if CountryCode = '' then
            exit('SA');
        exit(CountryCode);
    end;

    local procedure InvoiceTypeCode(SalesInvoiceHeader: Record "Sales Invoice Header"): Code[3]
    begin
        // 383 = debit note, 388 = tax invoice
        if SalesInvoiceHeader."CIT ZATCA Debit Note" then
            exit('383');
        exit('388');
    end;
}
