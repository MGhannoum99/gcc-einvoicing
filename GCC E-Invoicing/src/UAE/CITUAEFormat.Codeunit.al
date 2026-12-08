namespace CloudIT.EInvoicing.UAE;

using Microsoft.eServices.EDocument;
using Microsoft.eServices.EDocument.IO.Peppol;
using Microsoft.Purchases.Document;
using Microsoft.Sales.Document;
using Microsoft.Sales.History;
using System.Utilities;

/// <summary>
/// E-Document format "PINT AE": runs the pre-send validation before posting, builds the PINT AE
/// XML for posted invoices and credit memos, and reads incoming supplier e-invoices. PINT AE is
/// UBL 2.1, so incoming documents go through Microsoft's UBL reader ("EDoc Import PEPPOL BIS 3.0"),
/// which finds the vendor by TRN or by its 0235 participant ID and drafts a purchase invoice.
/// </summary>
codeunit 70100203 "CIT UAE Format" implements "E-Document"
{
    Access = Internal;

    var
        UnsupportedDocErr: Label 'UAE e-invoices support sales invoices and credit memos only.';

    procedure Check(var SourceDocumentHeader: RecordRef; EDocumentService: Record "E-Document Service"; EDocumentProcessingPhase: Enum "E-Document Processing Phase")
    var
        SalesHeader: Record "Sales Header";
        TempHeader: Record "CIT UAE Doc. Header" temporary;
        TempLines: Record "CIT UAE Doc. Line" temporary;
        TempIssues: Record "CIT UAE Validation Issue" temporary;
        Mapping: Codeunit "CIT UAE Mapping";
        Validator: Codeunit "CIT UAE Validator";
    begin
        if SourceDocumentHeader.Number() <> Database::"Sales Header" then
            exit;
        SourceDocumentHeader.SetTable(SalesHeader);
        Mapping.FromSalesHeader(SalesHeader, TempHeader, TempLines);
        if not Validator.Validate(TempHeader, TempLines, TempIssues) then
            Error(Validator.Summary(TempIssues));
    end;

    procedure Create(EDocumentService: Record "E-Document Service"; var EDocument: Record "E-Document"; var SourceDocumentHeader: RecordRef; var SourceDocumentLines: RecordRef; var TempBlob: Codeunit "Temp Blob")
    var
        Setup: Record "CIT UAE Setup";
        Submission: Record "CIT UAE Submission";
        SalesInvoiceHeader: Record "Sales Invoice Header";
        SalesCrMemoHeader: Record "Sales Cr.Memo Header";
        TempHeader: Record "CIT UAE Doc. Header" temporary;
        TempLines: Record "CIT UAE Doc. Line" temporary;
        TempIssues: Record "CIT UAE Validation Issue" temporary;
        Mapping: Codeunit "CIT UAE Mapping";
        Validator: Codeunit "CIT UAE Validator";
        Builder: Codeunit "CIT UAE PINT Builder";
        OutStr: OutStream;
    begin
        case SourceDocumentHeader.Number() of
            Database::"Sales Invoice Header":
                begin
                    SourceDocumentHeader.SetTable(SalesInvoiceHeader);
                    Mapping.FromSalesInvoice(SalesInvoiceHeader, TempHeader, TempLines);
                end;
            Database::"Sales Cr.Memo Header":
                begin
                    SourceDocumentHeader.SetTable(SalesCrMemoHeader);
                    Mapping.FromSalesCrMemo(SalesCrMemoHeader, TempHeader, TempLines);
                end;
            else
                Error(UnsupportedDocErr);
        end;
        if not Validator.Validate(TempHeader, TempLines, TempIssues) then
            Error(Validator.Summary(TempIssues));

        Setup.GetRecordOnce();
        Submission.Init();
        Submission."E-Document Entry No." := EDocument."Entry No";
        Submission."Document No." := TempHeader."Document No.";
        Submission."Document UUID" := TempHeader."Document UUID";
        Submission.ASP := Setup.ASP;
        Submission.Status := Submission.Status::Created;
        if not Submission.Insert() then
            Submission.Modify();

        TempBlob.CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText('<?xml version="1.0" encoding="UTF-8"?>' + Builder.Build(TempHeader, TempLines));
    end;

    procedure CreateBatch(EDocumentService: Record "E-Document Service"; var EDocuments: Record "E-Document"; var SourceDocumentHeaders: RecordRef; var SourceDocumentsLines: RecordRef; var TempBlob: Codeunit "Temp Blob")
    begin
        // ASP APIs take one document per call; batch mode is not used.
    end;

    procedure GetBasicInfoFromReceivedDocument(var EDocument: Record "E-Document"; var TempBlob: Codeunit "Temp Blob")
    var
        ImportPeppol: Codeunit "EDoc Import PEPPOL BIS 3.0";
    begin
        ImportPeppol.ParseBasicInfo(EDocument, TempBlob);
    end;

    procedure GetCompleteInfoFromReceivedDocument(var EDocument: Record "E-Document"; var CreatedDocumentHeader: RecordRef; var CreatedDocumentLines: RecordRef; var TempBlob: Codeunit "Temp Blob")
    var
        TempPurchaseHeader: Record "Purchase Header" temporary;
        TempPurchaseLine: Record "Purchase Line" temporary;
        ImportPeppol: Codeunit "EDoc Import PEPPOL BIS 3.0";
    begin
        ImportPeppol.ParseCompleteInfo(EDocument, TempPurchaseHeader, TempPurchaseLine, TempBlob);
        CreatedDocumentHeader.GetTable(TempPurchaseHeader);
        CreatedDocumentLines.GetTable(TempPurchaseLine);
    end;
}
