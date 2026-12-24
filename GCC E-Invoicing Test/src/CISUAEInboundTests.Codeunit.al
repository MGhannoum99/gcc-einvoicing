namespace CloudIT.EInvoicing.Test;

using CloudIT.EInvoicing.UAE;
using Microsoft.eServices.EDocument;
using Microsoft.Purchases.Document;
using Microsoft.Purchases.Vendor;
using System.TestLibraries.Utilities;
using System.Utilities;

/// <summary>
/// Incoming supplier e-invoices: a PINT AE invoice or credit note from a UAE supplier goes through the
/// "PINT AE" e-document format, which reads it with Microsoft's UBL reader. The vendor is found by the
/// supplier TRN and the e-document framework gets the purchase header and lines that it turns into a
/// draft purchase invoice or credit memo. The sample documents come from the PINT AE builder, whose
/// output passes the official PINT AE 1.0.5 schematron.
/// </summary>
codeunit 70828171 "CIS UAE Inbound Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";
        SupplierTrnTxt: Label '100000000977003', Locked = true;

    [Test]
    procedure SupplierInvoiceBecomesDraftPurchaseInvoice()
    var
        TempHeader: Record "CIS UAE Doc. Header" temporary;
        TempLines: Record "CIS UAE Doc. Line" temporary;
        Vendor: Record Vendor;
        EDocument: Record "E-Document";
        PurchaseHeader: Record "Purchase Header";
        PurchaseLine: Record "Purchase Line";
        TempBlob: Codeunit "Temp Blob";
        EDocFormat: Interface "E-Document";
        HeaderRef: RecordRef;
        LinesRef: RecordRef;
    begin
        CreateSupplierInvoice(TempHeader, TempLines);
        CreateVendor(Vendor);
        WriteXml(TempHeader, TempLines, TempBlob);

        EDocFormat := Enum::"E-Document Format"::"CIS UAE PINT AE";
        EDocFormat.GetBasicInfoFromReceivedDocument(EDocument, TempBlob);
        Assert.AreEqual(EDocument."Document Type"::"Purchase Invoice", EDocument."Document Type", 'Document type');
        Assert.AreEqual(Vendor."No.", EDocument."Bill-to/Pay-to No.", 'Vendor is found by the supplier TRN');
        Assert.AreEqual('SUP-INV-001', EDocument."Incoming E-Document No.", 'Supplier invoice number');
        Assert.AreEqual(1300, EDocument."Amount Excl. VAT", 'Amount excl. VAT');
        Assert.AreEqual(1345, EDocument."Amount Incl. VAT", 'Amount incl. VAT');
        Assert.AreEqual(DMY2Date(15, 1, 2027), EDocument."Document Date", 'Invoice date');
        Assert.AreEqual(DMY2Date(14, 2, 2027), EDocument."Due Date", 'Due date');

        EDocFormat.GetCompleteInfoFromReceivedDocument(EDocument, HeaderRef, LinesRef, TempBlob);
        Assert.IsTrue(HeaderRef.FindFirst(), 'Purchase header');
        Assert.AreEqual(Format(PurchaseHeader."Document Type"::Invoice), Format(HeaderRef.Field(PurchaseHeader.FieldNo("Document Type")).Value()), 'Draft purchase invoice');
        Assert.AreEqual(Vendor."No.", Format(HeaderRef.Field(PurchaseHeader.FieldNo("Buy-from Vendor No.")).Value()), 'Buy-from vendor');
        Assert.AreEqual('SUP-INV-001', Format(HeaderRef.Field(PurchaseHeader.FieldNo("Vendor Invoice No.")).Value()), 'Vendor invoice no.');

        Assert.AreEqual(2, LinesRef.Count(), 'Both supplier lines are read');
        LinesRef.FindFirst();
        Assert.AreEqual('Office chair', Format(LinesRef.Field(PurchaseLine.FieldNo(Description)).Value()), 'Line description (item name)');
        Assert.AreEqual(4, DecimalValue(LinesRef, PurchaseLine.FieldNo(Quantity)), 'Line quantity');
        Assert.AreEqual(200, DecimalValue(LinesRef, PurchaseLine.FieldNo("Direct Unit Cost")), 'Line unit cost');
        Assert.AreEqual(5, DecimalValue(LinesRef, PurchaseLine.FieldNo("VAT %")), 'Line VAT %');
        Assert.AreEqual('H87', Format(LinesRef.Field(PurchaseLine.FieldNo("Unit of Measure Code")).Value()), 'Unit of measure (UN/ECE code)');
        LinesRef.Next();
        Assert.AreEqual('Residential lease', Format(LinesRef.Field(PurchaseLine.FieldNo(Description)).Value()), 'Second line');
        Assert.AreEqual(0, DecimalValue(LinesRef, PurchaseLine.FieldNo("VAT %")), 'Exempt line VAT %');
    end;

    [Test]
    procedure SupplierCreditNoteBecomesDraftPurchaseCreditMemo()
    var
        TempHeader: Record "CIS UAE Doc. Header" temporary;
        TempLines: Record "CIS UAE Doc. Line" temporary;
        Vendor: Record Vendor;
        EDocument: Record "E-Document";
        PurchaseHeader: Record "Purchase Header";
        PurchaseLine: Record "Purchase Line";
        TempBlob: Codeunit "Temp Blob";
        EDocFormat: Interface "E-Document";
        HeaderRef: RecordRef;
        LinesRef: RecordRef;
    begin
        CreateSupplierInvoice(TempHeader, TempLines);
        TempHeader."Type Code" := '381';
        TempHeader."Document No." := 'SUP-CN-001';
        TempHeader."Credit Reason" := 'DL8.61.1.A';
        TempHeader."Billing Reference No." := 'SUP-INV-001';
        TempHeader."Billing Reference Date" := DMY2Date(15, 1, 2027);
        TempHeader.Modify();
        CreateVendor(Vendor);
        WriteXml(TempHeader, TempLines, TempBlob);

        EDocFormat := Enum::"E-Document Format"::"CIS UAE PINT AE";
        EDocFormat.GetBasicInfoFromReceivedDocument(EDocument, TempBlob);
        Assert.AreEqual(EDocument."Document Type"::"Purchase Credit Memo", EDocument."Document Type", 'Document type');
        Assert.AreEqual(Vendor."No.", EDocument."Bill-to/Pay-to No.", 'Vendor is found by the supplier TRN');
        Assert.AreEqual('SUP-CN-001', EDocument."Incoming E-Document No.", 'Supplier credit note number');

        EDocFormat.GetCompleteInfoFromReceivedDocument(EDocument, HeaderRef, LinesRef, TempBlob);
        Assert.IsTrue(HeaderRef.FindFirst(), 'Purchase header');
        Assert.AreEqual(Format(PurchaseHeader."Document Type"::"Credit Memo"), Format(HeaderRef.Field(PurchaseHeader.FieldNo("Document Type")).Value()), 'Draft purchase credit memo');
        Assert.AreEqual(2, LinesRef.Count(), 'Both credit note lines are read');
        LinesRef.FindFirst();
        Assert.AreEqual(4, DecimalValue(LinesRef, PurchaseLine.FieldNo(Quantity)), 'Credited quantity');
    end;

    local procedure DecimalValue(var RecRef: RecordRef; FieldNo: Integer): Decimal
    var
        Value: Decimal;
    begin
        Value := RecRef.Field(FieldNo).Value();
        exit(Value);
    end;

    local procedure WriteXml(var TempHeader: Record "CIS UAE Doc. Header" temporary; var TempLines: Record "CIS UAE Doc. Line" temporary; var TempBlob: Codeunit "Temp Blob")
    var
        Builder: Codeunit "CIS UAE PINT Builder";
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText(Builder.Build(TempHeader, TempLines));
    end;

    local procedure CreateVendor(var Vendor: Record Vendor)
    begin
        Vendor.SetRange("VAT Registration No.", SupplierTrnTxt);
        Vendor.DeleteAll();
        Vendor.Reset();
        Vendor.Init();
        Vendor."No." := 'CISUAESUP01';
        Vendor.Name := 'Gulf Office Supplies LLC';
        Vendor."VAT Registration No." := SupplierTrnTxt;
        if not Vendor.Insert() then
            Vendor.Modify();
    end;

    /// <summary>A supplier's tax invoice to us: one standard rated line and one exempt line.</summary>
    local procedure CreateSupplierInvoice(var TempHeader: Record "CIS UAE Doc. Header" temporary; var TempLines: Record "CIS UAE Doc. Line" temporary)
    begin
        TempHeader.Init();
        TempHeader."Document No." := 'SUP-INV-001';
        TempHeader."Document UUID" := CreateGuid();
        TempHeader."Issue Date" := DMY2Date(15, 1, 2027);
        TempHeader."Due Date" := DMY2Date(14, 2, 2027);
        TempHeader."Type Code" := '380';
        TempHeader."Transaction Type" := '00000000';
        TempHeader."Currency Code" := 'AED';
        TempHeader."Payment Means Code" := '30';
        TempHeader."Payee IBAN" := 'AE070331234567890123456';
        TempHeader."Buyer Reference" := 'PO-7781';
        TempHeader."Seller Name" := 'Gulf Office Supplies LLC';
        TempHeader."Seller TIN" := '1000000977';
        TempHeader."Seller TRN" := SupplierTrnTxt;
        TempHeader."Seller Legal Reg. Type" := TempHeader."Seller Legal Reg. Type"::TL;
        TempHeader."Seller Legal Reg. ID" := 'TL-554433';
        TempHeader."Seller Legal Reg. Authority" := 'Dubai DET';
        TempHeader."Seller Street" := 'Al Quoz Industrial 3';
        TempHeader."Seller City" := 'Dubai';
        TempHeader."Seller Subdivision" := 'DXB';
        TempHeader."Seller Country" := 'AE';
        TempHeader."Buyer Name" := 'Cloud IT Test Buyer LLC';
        TempHeader."Buyer Status" := TempHeader."Buyer Status"::Participant;
        TempHeader."Buyer Endpoint" := '1000000001';
        TempHeader."Buyer TRN" := '100000000100003';
        TempHeader."Buyer Street" := 'Sheikh Zayed Road 1';
        TempHeader."Buyer City" := 'Dubai';
        TempHeader."Buyer Subdivision" := 'DXB';
        TempHeader."Buyer Country" := 'AE';
        TempHeader.Insert();

        AddLine(TempLines, 10000, 'Office chair', 4, 200, 800, 40, 'S', 5, '');
        AddLine(TempLines, 20000, 'Residential lease', 1, 500, 500, 0, 'E', 0, 'DL8.46.2');
    end;

    local procedure AddLine(var TempLines: Record "CIS UAE Doc. Line" temporary; LineNo: Integer; Name: Text[100]; Quantity: Decimal; UnitPrice: Decimal; LineAmount: Decimal; VatAmount: Decimal; Category: Code[2]; VatPercent: Decimal; ExemptionCode: Code[20])
    begin
        TempLines.Init();
        TempLines."Line No." := LineNo;
        TempLines.Name := Name;
        TempLines.Description := Name;
        TempLines.Quantity := Quantity;
        TempLines."Unit Code" := 'H87';
        TempLines."Unit Price" := UnitPrice;
        TempLines."Line Amount" := LineAmount;
        TempLines."VAT Amount" := VatAmount;
        TempLines."Tax Category" := Category;
        TempLines."VAT %" := VatPercent;
        TempLines."Exemption Code" := ExemptionCode;
        if ExemptionCode <> '' then
            TempLines."Exemption Reason" := 'Supply of residential units';
        TempLines."VAT Setup Key" := 'TEST / TEST';
        TempLines.Insert();
    end;
}
