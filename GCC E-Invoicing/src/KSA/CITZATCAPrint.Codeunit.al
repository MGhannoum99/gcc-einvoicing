namespace CloudIT.EInvoicing.KSA;

using Microsoft.Foundation.Company;
using Microsoft.Sales.Customer;
using System.Text;

/// <summary>
/// Data for the printed ZATCA invoice: the QR code (ZATCA's cleared QR for standard invoices,
/// our own for simplified ones), the bilingual document title and the seller block.
/// </summary>
codeunit 70100022 "CIT ZATCA Print"
{
    Access = Public;

    var
        TaxInvoiceEnTxt: Label 'Tax Invoice', Locked = true;
        TaxInvoiceArTxt: Label 'فاتورة ضريبية', Locked = true;
        SimplifiedEnTxt: Label 'Simplified Tax Invoice', Locked = true;
        SimplifiedArTxt: Label 'فاتورة ضريبية مبسطة', Locked = true;
        CreditNoteEnTxt: Label 'Credit Note', Locked = true;
        CreditNoteArTxt: Label 'إشعار دائن', Locked = true;
        DebitNoteEnTxt: Label 'Debit Note', Locked = true;
        DebitNoteArTxt: Label 'إشعار مدين', Locked = true;
        QrXPathTxt: Label '//*[local-name()=''AdditionalDocumentReference''][*[local-name()=''ID'']=''QR'']//*[local-name()=''EmbeddedDocumentBinaryObject'']', Locked = true;

    /// <summary>The QR text to print for a posted document, or '' if it has not been sent to ZATCA.</summary>
    procedure GetQrText(DocumentNo: Code[20]): Text
    var
        Submission: Record "CIT ZATCA Submission";
        Qr: Text;
    begin
        if not FindSubmission(DocumentNo, Submission) then
            exit('');
        // A cleared (standard) invoice carries ZATCA's own QR; print that one.
        Qr := QrFromXml(Submission.GetBlobText(Submission.FieldNo("Cleared XML")));
        if Qr = '' then
            Qr := QrFromXml(Submission.GetBlobText(Submission.FieldNo("Signed XML")));
        exit(Qr);
    end;

    /// <summary>QR text encoded for the IDAutomation2D font, which Business Central online provides.</summary>
    procedure EncodeQrFont(QrText: Text): Text
    var
        BarcodeFontProvider2D: Interface "Barcode Font Provider 2D";
    begin
        if QrText = '' then
            exit('');
        BarcodeFontProvider2D := Enum::"Barcode Font Provider 2D"::IDAutomation2D;
        exit(BarcodeFontProvider2D.EncodeFont(QrText, Enum::"Barcode Symbology 2D"::"QR-Code"));
    end;

    procedure IsSimplified(DocumentNo: Code[20]; CustomerNo: Code[20]): Boolean
    var
        Submission: Record "CIT ZATCA Submission";
        Customer: Record Customer;
    begin
        if FindSubmission(DocumentNo, Submission) then
            exit(Submission.Simplified);
        if Customer.Get(CustomerNo) then
            exit(Customer."CIT ZATCA Simplified");
    end;

    /// <summary>Title in English and Arabic. Kind: 0 invoice, 1 credit note, 2 debit note.</summary>
    procedure GetTitles(Kind: Integer; Simplified: Boolean; var TitleEn: Text; var TitleAr: Text)
    begin
        case Kind of
            1:
                begin
                    TitleEn := CreditNoteEnTxt;
                    TitleAr := CreditNoteArTxt;
                end;
            2:
                begin
                    TitleEn := DebitNoteEnTxt;
                    TitleAr := DebitNoteArTxt;
                end;
            else
                if Simplified then begin
                    TitleEn := SimplifiedEnTxt;
                    TitleAr := SimplifiedArTxt;
                end else begin
                    TitleEn := TaxInvoiceEnTxt;
                    TitleAr := TaxInvoiceArTxt;
                end;
        end;
        // Notes carry the invoice type: a simplified credit note is still simplified.
        if (Kind <> 0) and Simplified then begin
            TitleEn := SimplifiedEnTxt + ' - ' + TitleEn;
            TitleAr := TitleAr + ' - ' + SimplifiedArTxt;
        end;
    end;

    procedure GetSeller(var NameEn: Text; var NameAr: Text; var VatNo: Text; var CrNo: Text; var Address: Text)
    var
        CompanyInformation: Record "Company Information";
        Setup: Record "CIT ZATCA Setup";
    begin
        CompanyInformation.Get();
        if Setup.Get() then;
        NameEn := Setup."Seller Name";
        if NameEn = '' then
            NameEn := CompanyInformation.Name;
        NameAr := Setup."Seller Name Arabic";
        VatNo := CompanyInformation."VAT Registration No.";
        CrNo := CompanyInformation.CITZATCASellerCrNo();
        Address := JoinAddress(CompanyInformation."CIT ZATCA Building No.", CompanyInformation.Address, CompanyInformation."CIT ZATCA District",
            CompanyInformation.City, CompanyInformation."Post Code", CompanyInformation."CIT ZATCA Additional No.");
    end;

    procedure JoinAddress(BuildingNo: Text; Street: Text; District: Text; City: Text; PostCode: Text; AdditionalNo: Text): Text
    var
        Parts: List of [Text];
        Part: Text;
        Result: TextBuilder;
    begin
        Parts.Add(DelChr(BuildingNo + ' ' + Street, '<>', ' '));
        Parts.Add(District);
        Parts.Add(DelChr(City + ' ' + PostCode, '<>', ' '));
        if AdditionalNo <> '' then
            Parts.Add(AdditionalNo);
        foreach Part in Parts do
            if Part <> '' then begin
                if Result.Length() > 0 then
                    Result.Append(', ');
                Result.Append(Part);
            end;
        exit(Result.ToText());
    end;

    local procedure FindSubmission(DocumentNo: Code[20]; var Submission: Record "CIT ZATCA Submission"): Boolean
    begin
        Submission.SetRange("Document No.", DocumentNo);
        Submission.SetFilter("HTTP Status", '200|202');
        if Submission.FindLast() then
            exit(true);
        Submission.SetRange("HTTP Status");
        exit(Submission.FindLast());
    end;

    local procedure QrFromXml(Xml: Text): Text
    var
        Document: XmlDocument;
        Node: XmlNode;
    begin
        if Xml = '' then
            exit('');
        if not XmlDocument.ReadFrom(Xml, Document) then
            exit('');
        if not Document.SelectSingleNode(QrXPathTxt, Node) then
            exit('');
        exit(Node.AsXmlElement().InnerText());
    end;
}
