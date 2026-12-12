namespace CloudIT.EInvoicing.KSA;

using Microsoft.Sales.History;

/// <summary>Bilingual (Arabic/English) printout with the ZATCA QR code. Choose it in Report Selection - Sales.</summary>
report 70100000 "CIT ZATCA Sales Invoice"
{
    Caption = 'ZATCA Sales Invoice';
    DefaultRenderingLayout = ZATCABilingual;
    UsageCategory = None;

    dataset
    {
        dataitem(Header; "Sales Invoice Header")
        {
            RequestFilterFields = "No.", "Sell-to Customer No.";
            column(TitleEn; TitleEn) { }
            column(TitleAr; TitleAr) { }
            column(No; "No.") { }
            column(IssueDate; Format("Posting Date", 0, '<Day,2>/<Month,2>/<Year4>')) { }
            column(IssueTime; Format(DT2Time(SystemCreatedAt), 0, '<Hours24,2>:<Minutes,2>')) { }
            column(SupplyDate; SupplyDate) { }
            column(CurrencyCode; CurrencyCode) { }
            column(SellerNameEn; SellerNameEn) { }
            column(SellerNameAr; SellerNameAr) { }
            column(SellerVatNo; SellerVatNo) { }
            column(SellerCrNo; SellerCrNo) { }
            column(SellerAddress; SellerAddress) { }
            column(BuyerName; "Bill-to Name") { }
            column(BuyerVatNo; "VAT Registration No.") { }
            column(BuyerAddress; BuyerAddress) { }
            column(OrigInvoiceNo; OrigInvoiceNo) { }
            column(Reason; Reason) { }
            column(TotalExclVat; Format(Amount, 0, '<Precision,2:2><Standard Format,0>')) { }
            column(TotalVat; Format("Amount Including VAT" - Amount, 0, '<Precision,2:2><Standard Format,0>')) { }
            column(TotalInclVat; Format("Amount Including VAT", 0, '<Precision,2:2><Standard Format,0>')) { }
            column(QrCode; QrFontText) { }
            column(QrMissing; QrMissing) { }
            dataitem(Line; "Sales Invoice Line")
            {
                DataItemLink = "Document No." = field("No.");
                DataItemTableView = sorting("Document No.", "Line No.") where(Quantity = filter(<> 0));
                column(LineDescription; Description) { }
                column(LineQuantity; Format(Quantity, 0, '<Precision,0:5><Standard Format,0>')) { }
                column(LineUnit; "Unit of Measure Code") { }
                column(LineUnitPrice; Format("Unit Price", 0, '<Precision,2:5><Standard Format,0>')) { }
                column(LineDiscount; Format("Line Discount Amount" + "Inv. Discount Amount", 0, '<Precision,2:2><Standard Format,0>')) { }
                column(LineVatPct; Format("VAT %", 0, '<Precision,0:2><Standard Format,0>')) { }
                column(LineAmount; Format(Amount, 0, '<Precision,2:2><Standard Format,0>')) { }
                column(LineVatAmount; Format("Amount Including VAT" - Amount, 0, '<Precision,2:2><Standard Format,0>')) { }
                column(LineTotal; Format("Amount Including VAT", 0, '<Precision,2:2><Standard Format,0>')) { }
            }

            trigger OnAfterGetRecord()
            var
                QrText: Text;
                Simplified: Boolean;
            begin
                Simplified := Print.IsSimplified("No.", "Bill-to Customer No.");
                Print.GetTitles(DebitNoteKind(), Simplified, TitleEn, TitleAr);
                BuyerAddress := Print.JoinAddress('', "Bill-to Address", "Bill-to Address 2", "Bill-to City", "Bill-to Post Code", '');
                SupplyDate := Format(SupplyDateValue(), 0, '<Day,2>/<Month,2>/<Year4>');
                CurrencyCode := "Currency Code";
                if CurrencyCode = '' then
                    CurrencyCode := 'SAR';
                OrigInvoiceNo := Header."CIT ZATCA Orig. Invoice No.";
                Reason := Header."CIT ZATCA Note Reason";
                QrText := Print.GetQrText("No.");
                QrMissing := QrText = '';
                QrFontText := Print.EncodeQrFont(QrText);
            end;
        }
    }

    rendering
    {
        layout(ZATCABilingual)
        {
            Type = Word;
            LayoutFile = './src/KSA/Layouts/CITZATCASalesInvoice.docx';
            Caption = 'ZATCA bilingual';
            Summary = 'Arabic and English invoice with the ZATCA QR code.';
        }
    }

    labels
    {
        NoLblEn = 'Number', Locked = true;
        NoLblAr = 'الرقم', Locked = true;
        IssueDateLblEn = 'Issue date', Locked = true;
        IssueDateLblAr = 'تاريخ الإصدار', Locked = true;
        SupplyDateLblEn = 'Supply date', Locked = true;
        SupplyDateLblAr = 'تاريخ التوريد', Locked = true;
        SellerLblEn = 'Seller', Locked = true;
        SellerLblAr = 'البائع', Locked = true;
        BuyerLblEn = 'Buyer', Locked = true;
        BuyerLblAr = 'المشتري', Locked = true;
        VatNoLblEn = 'VAT number', Locked = true;
        VatNoLblAr = 'الرقم الضريبي', Locked = true;
        CrNoLblEn = 'CR number', Locked = true;
        CrNoLblAr = 'رقم السجل التجاري', Locked = true;
        AddressLblEn = 'Address', Locked = true;
        AddressLblAr = 'العنوان', Locked = true;
        DescriptionLblEn = 'Description', Locked = true;
        DescriptionLblAr = 'الوصف', Locked = true;
        QuantityLblEn = 'Quantity', Locked = true;
        QuantityLblAr = 'الكمية', Locked = true;
        UnitPriceLblEn = 'Unit price', Locked = true;
        UnitPriceLblAr = 'سعر الوحدة', Locked = true;
        DiscountLblEn = 'Discount', Locked = true;
        DiscountLblAr = 'الخصم', Locked = true;
        VatPctLblEn = 'VAT %', Locked = true;
        VatPctLblAr = 'نسبة الضريبة', Locked = true;
        VatAmountLblEn = 'VAT amount', Locked = true;
        VatAmountLblAr = 'مبلغ الضريبة', Locked = true;
        LineAmountLblEn = 'Amount excl. VAT', Locked = true;
        LineAmountLblAr = 'المبلغ غير شامل الضريبة', Locked = true;
        LineTotalLblEn = 'Amount incl. VAT', Locked = true;
        LineTotalLblAr = 'المبلغ شامل الضريبة', Locked = true;
        TotalExclLblEn = 'Total excl. VAT', Locked = true;
        TotalExclLblAr = 'الإجمالي غير شامل ضريبة القيمة المضافة', Locked = true;
        TotalVatLblEn = 'Total VAT', Locked = true;
        TotalVatLblAr = 'إجمالي ضريبة القيمة المضافة', Locked = true;
        TotalInclLblEn = 'Total incl. VAT', Locked = true;
        TotalInclLblAr = 'الإجمالي شامل ضريبة القيمة المضافة', Locked = true;
        OrigInvoiceLblEn = 'Original invoice', Locked = true;
        OrigInvoiceLblAr = 'الفاتورة الأصلية', Locked = true;
        ReasonLblEn = 'Reason', Locked = true;
        ReasonLblAr = 'السبب', Locked = true;
        CurrencyLblEn = 'Currency', Locked = true;
        CurrencyLblAr = 'العملة', Locked = true;
    }

    trigger OnPreReport()
    begin
        Print.GetSeller(SellerNameEn, SellerNameAr, SellerVatNo, SellerCrNo, SellerAddress);
    end;

    var
        Print: Codeunit "CIT ZATCA Print";
        TitleEn: Text;
        TitleAr: Text;
        SellerNameEn: Text;
        SellerNameAr: Text;
        SellerVatNo: Text;
        SellerCrNo: Text;
        SellerAddress: Text;
        BuyerAddress: Text;
        SupplyDate: Text;
        CurrencyCode: Text;
        OrigInvoiceNo: Text;
        Reason: Text;
        QrFontText: Text;
        QrMissing: Boolean;

    local procedure DebitNoteKind(): Integer
    begin
        if Header."CIT ZATCA Debit Note" then
            exit(2);
        exit(0);
    end;

    local procedure SupplyDateValue(): Date
    begin
        if Header."Shipment Date" <> 0D then
            exit(Header."Shipment Date");
        exit(Header."Posting Date");
    end;
}
