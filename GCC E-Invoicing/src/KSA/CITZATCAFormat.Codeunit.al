namespace CloudIT.EInvoicing.KSA;

using CloudIT.EInvoicing.Core;
using Microsoft.eServices.EDocument;
using Microsoft.Finance.VAT.Setup;
using Microsoft.Foundation.Company;
using Microsoft.Sales.Customer;
using Microsoft.Sales.Document;
using Microsoft.Sales.History;
using System.Utilities;

/// <summary>
/// E-Document format "ZATCA UBL 2.1": checks master data before posting and builds the
/// signed invoice XML. The hash chain advances here, inside the transaction that creates
/// the E-Document, so ICV and PIH follow creation order.
/// </summary>
codeunit 70827591 "CIT ZATCA Format" implements "E-Document"
{
    Access = Internal;

    var
        MissingFieldErr: Label '%1 is required for ZATCA e-invoices. Fill it in on %2.', Comment = '%1 = field caption, %2 = table caption';
        UnsupportedDocErr: Label 'ZATCA e-invoices support posted sales invoices and credit memos only.';
        NoEgsErr: Label 'Choose a default EGS unit in ZATCA Setup before posting.';
        EgsNotActiveErr: Label 'EGS unit %1 has no production CSID yet. Finish onboarding in the ZATCA setup guide.', Comment = '%1 = EGS unit code';
        NoteReasonErr: Label 'Enter the ZATCA note reason on the credit memo, for example Goods returned. ZATCA requires it on every credit note.';
        DebitNoteReasonErr: Label 'Enter the ZATCA note reason on the debit note, for example Price increase. ZATCA requires it on every debit note.';
        DebitNoteNoOrigErr: Label 'Fill in Original invoice no. with the invoice this debit note adds to. ZATCA requires it on every debit note.';
        NoBillingReferenceErr: Label 'Fill in Applies-to Doc. No. with the invoice this credit memo corrects. ZATCA requires the original invoice number on every credit note.';
        BuyerVatInvalidErr: Label 'The customer VAT registration no. %1 is not a valid Saudi VAT number. It must have 15 digits and start and end with 3.', Comment = '%1 = VAT registration number';
        BuyerVatSameErr: Label 'The customer VAT registration no. is the same as your company''s. ZATCA rejects invoices where buyer and seller are the same.';
        StandardRateCategoryErr: Label 'VAT posting setup %1 / %2 charges %3 percent VAT, so its ZATCA VAT category must be S. Change it on the VAT Posting Setup page.', Comment = '%1 = VAT business posting group, %2 = VAT product posting group, %3 = VAT percent';
        ZeroRateCategoryErr: Label 'VAT posting setup %1 / %2 charges 0 percent VAT, so its ZATCA VAT category must be Z, E or O, with an exemption code. Change it on the VAT Posting Setup page.', Comment = '%1 = VAT business posting group, %2 = VAT product posting group';
        PricesInclVatErr: Label 'Prices including VAT are not supported yet for ZATCA e-invoices.';

    procedure Check(var SourceDocumentHeader: RecordRef; EDocumentService: Record "E-Document Service"; EDocumentProcessingPhase: Enum "E-Document Processing Phase")
    var
        CompanyInformation: Record "Company Information";
        Setup: Record "CIT ZATCA Setup";
        SalesHeader: Record "Sales Header";
        Customer: Record Customer;
    begin
        CompanyInformation.Get();
        RequireField(CompanyInformation."VAT Registration No." <> '', CompanyInformation.FieldCaption("VAT Registration No."), CompanyInformation.TableCaption());
        RequireField(CompanyInformation."CIT ZATCA Building No." <> '', CompanyInformation.FieldCaption("CIT ZATCA Building No."), CompanyInformation.TableCaption());
        RequireField(CompanyInformation."CIT ZATCA District" <> '', CompanyInformation.FieldCaption("CIT ZATCA District"), CompanyInformation.TableCaption());
        RequireField(CompanyInformation."Post Code" <> '', CompanyInformation.FieldCaption("Post Code"), CompanyInformation.TableCaption());
        Setup.GetRecordOnce();
        if Setup."Default EGS Unit" = '' then
            Error(NoEgsErr);

        if SourceDocumentHeader.Number() <> Database::"Sales Header" then
            exit;
        SourceDocumentHeader.SetTable(SalesHeader);
        if SalesHeader."Prices Including VAT" then
            Error(PricesInclVatErr);
        if SalesHeader."Document Type" in [SalesHeader."Document Type"::"Credit Memo", SalesHeader."Document Type"::"Return Order"] then begin
            if SalesHeader."CIT ZATCA Note Reason" = '' then
                Error(NoteReasonErr);
            // ZATCA needs the original invoice number on every credit note (billing reference).
            if SalesHeader."Applies-to Doc. No." = '' then
                Error(NoBillingReferenceErr);
        end;
        if SalesHeader."CIT ZATCA Debit Note" then begin
            if SalesHeader."CIT ZATCA Note Reason" = '' then
                Error(DebitNoteReasonErr);
            if SalesHeader."CIT ZATCA Orig. Invoice No." = '' then
                Error(DebitNoteNoOrigErr);
        end;
        if Customer.Get(SalesHeader."Bill-to Customer No.") then
            if not Customer."CIT ZATCA Simplified" then begin
                // Standard (B2B) invoices need the buyer's address, and a VAT number or another ID.
                RequireField(SalesHeader."Bill-to Address" <> '', SalesHeader.FieldCaption("Bill-to Address"), SalesHeader.TableCaption());
                RequireField(SalesHeader."Bill-to City" <> '', SalesHeader.FieldCaption("Bill-to City"), SalesHeader.TableCaption());
                RequireField((SalesHeader."VAT Registration No." <> '') or (Customer."CIT ZATCA Buyer ID" <> ''), SalesHeader.FieldCaption("VAT Registration No."), SalesHeader.TableCaption());
                CheckBuyerVatNo(SalesHeader."VAT Registration No.", CompanyInformation."VAT Registration No.");
            end;
        CheckVatCategories(SalesHeader);
    end;

    procedure Create(EDocumentService: Record "E-Document Service"; var EDocument: Record "E-Document"; var SourceDocumentHeader: RecordRef; var SourceDocumentLines: RecordRef; var TempBlob: Codeunit "Temp Blob")
    var
        Setup: Record "CIT ZATCA Setup";
        EGSUnit: Record "CIT ZATCA EGS Unit";
        Submission: Record "CIT ZATCA Submission";
        SalesInvoiceHeader: Record "Sales Invoice Header";
        SalesCrMemoHeader: Record "Sales Cr.Memo Header";
        TempHeader: Record "CIT ZATCA Doc. Header" temporary;
        TempLines: Record "CIT ZATCA Doc. Line" temporary;
        Mapping: Codeunit "CIT ZATCA Mapping";
        Signer: Codeunit "CIT ZATCA Signer";
        KeyVault: Codeunit "CIT Key Vault Client";
        OutStr: OutStream;
        SignedXml: Text;
        InvoiceHash: Text;
    begin
        // An e-document is signed once. If it is exported again (for example to resend after an
        // error), reuse the signed XML so it keeps its counter value and the hash chain does not move.
        if Submission.Get(EDocument."Entry No") then begin
            SignedXml := Submission.GetBlobText(Submission.FieldNo("Signed XML"));
            if SignedXml <> '' then begin
                TempBlob.CreateOutStream(OutStr, TextEncoding::UTF8);
                OutStr.WriteText(SignedXml);
                exit;
            end;
        end;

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

        Setup.GetRecordOnce();
        // Lock the EGS unit: one writer at a time keeps ICV and PIH gap-free.
        EGSUnit.LockTable();
        EGSUnit.Get(Setup."Default EGS Unit");
        if EGSUnit.Status <> EGSUnit.Status::Active then
            Error(EgsNotActiveErr, EGSUnit.Code);
        EGSUnit.CheckEnvironment();
        TempHeader.ICV := EGSUnit."Last ICV" + 1;
        TempHeader.PIH := EGSUnit."Last Invoice Hash";
        TempHeader.Modify();

        KeyVault.Initialize(Setup."Entra Tenant ID", Setup."Entra Client ID", Setup.GetClientSecret(), Setup."Key Vault URL");
        SignedXml := Signer.SignInvoice(TempHeader, TempLines, EGSUnit.GetCertificate(true), EGSUnit."Key ID", KeyVault, InvoiceHash);

        EGSUnit."Last ICV" := TempHeader.ICV;
        EGSUnit."Last Invoice Hash" := CopyStr(InvoiceHash, 1, MaxStrLen(EGSUnit."Last Invoice Hash"));
        EGSUnit.Modify();

        Submission.Init();
        Submission."E-Document Entry No." := EDocument."Entry No";
        Submission."EGS Unit Code" := EGSUnit.Code;
        Submission.ICV := TempHeader.ICV;
        Submission."Invoice Hash" := CopyStr(InvoiceHash, 1, MaxStrLen(Submission."Invoice Hash"));
        Submission."Document UUID" := TempHeader."Document UUID";
        Submission.Simplified := TempHeader.Simplified;
        Submission."Document No." := TempHeader."Document No.";
        SignedXml := '<?xml version="1.0" encoding="UTF-8"?>' + SignedXml;
        Submission."Signed XML".CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText(SignedXml);
        if not Submission.Insert() then
            Submission.Modify();

        TempBlob.CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText(SignedXml);
    end;

    procedure CreateBatch(EDocumentService: Record "E-Document Service"; var EDocuments: Record "E-Document"; var SourceDocumentHeaders: RecordRef; var SourceDocumentsLines: RecordRef; var TempBlob: Codeunit "Temp Blob")
    begin
        // ZATCA APIs take one document per call; batch mode is not used.
    end;

    procedure GetBasicInfoFromReceivedDocument(var EDocument: Record "E-Document"; var TempBlob: Codeunit "Temp Blob")
    begin
        // Inbound documents are not part of the KSA module.
    end;

    procedure GetCompleteInfoFromReceivedDocument(var EDocument: Record "E-Document"; var CreatedDocumentHeader: RecordRef; var CreatedDocumentLines: RecordRef; var TempBlob: Codeunit "Temp Blob")
    begin
    end;

    local procedure RequireField(Condition: Boolean; FieldCaption: Text; TableCaption: Text)
    begin
        if not Condition then
            Error(MissingFieldErr, FieldCaption, TableCaption);
    end;

    local procedure CheckBuyerVatNo(BuyerVatNo: Text; SellerVatNo: Text)
    var
        Readiness: Codeunit "CIT ZATCA Readiness";
    begin
        if BuyerVatNo = '' then
            exit;
        if not Readiness.IsZatcaVatNo(BuyerVatNo) then
            Error(BuyerVatInvalidErr, BuyerVatNo);
        if BuyerVatNo = SellerVatNo then
            Error(BuyerVatSameErr);
    end;

    local procedure CheckVatCategories(SalesHeader: Record "Sales Header")
    var
        SalesLine: Record "Sales Line";
        VATPostingSetup: Record "VAT Posting Setup";
        Category: Code[2];
    begin
        SalesLine.SetRange("Document Type", SalesHeader."Document Type");
        SalesLine.SetRange("Document No.", SalesHeader."No.");
        SalesLine.SetFilter(Type, '<>%1', SalesLine.Type::" ");
        if SalesLine.FindSet() then
            repeat
                if VATPostingSetup.Get(SalesLine."VAT Bus. Posting Group", SalesLine."VAT Prod. Posting Group") then begin
                    // A blank category is sent as S, matching the mapping.
                    Category := VATPostingSetup."CIT ZATCA VAT Category";
                    if Category = '' then
                        Category := 'S';
                    if (SalesLine."VAT %" > 0) and (Category <> 'S') then
                        Error(StandardRateCategoryErr, VATPostingSetup."VAT Bus. Posting Group", VATPostingSetup."VAT Prod. Posting Group", SalesLine."VAT %");
                    if (SalesLine."VAT %" = 0) and (Category = 'S') then
                        Error(ZeroRateCategoryErr, VATPostingSetup."VAT Bus. Posting Group", VATPostingSetup."VAT Prod. Posting Group");
                end;
            until SalesLine.Next() = 0;
    end;
}
