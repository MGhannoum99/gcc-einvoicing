namespace CloudIT.EInvoicing.KSA;

using CloudIT.EInvoicing.Core;

/// <summary>
/// Produces the signed invoice: invoice hash, ECDSA signature through Key Vault,
/// XAdES signed properties, UBL signature extension and QR code
/// (technical guideline section 5, steps 1 to 6).
/// </summary>
codeunit 70100014 "CIT ZATCA Signer"
{
    Access = Public;

    var
        Bytes: Codeunit "CIT Bytes";
        Writer: Codeunit "CIT Canonical Xml Writer";
        DsNsTxt: Label 'http://www.w3.org/2000/09/xmldsig#', Locked = true;
        XadesNsTxt: Label 'http://uri.etsi.org/01903/v1.3.2#', Locked = true;
        Sha256AlgTxt: Label 'http://www.w3.org/2001/04/xmlenc#sha256', Locked = true;
        C14n11Txt: Label 'http://www.w3.org/2006/12/xml-c14n11', Locked = true;
        XPathAlgTxt: Label 'http://www.w3.org/TR/1999/REC-xpath-19991116', Locked = true;

    /// <summary>Returns the signed XML. InvoiceHashBase64 is what the APIs and the next invoice's PIH need.</summary>
    procedure SignInvoice(var Header: Record "CIT ZATCA Doc. Header"; var Lines: Record "CIT ZATCA Doc. Line"; CertificateBase64: Text; KeyId: Text; KeyVault: Codeunit "CIT Key Vault Client"; var InvoiceHashBase64: Text): Text
    var
        Builder: Codeunit "CIT ZATCA UBL Builder";
        X509: Codeunit "CIT X509 Reader";
        QR: Codeunit "CIT ZATCA QR";
        HashInput: Text;
        InvoiceHash: List of [Integer];
        SigningDigest: List of [Integer];
        SignatureDer: List of [Integer];
        SignatureBase64: Text;
        PublicKeyInfo: List of [Integer];
        CertSignature: List of [Integer];
        SignedProperties: Text;
        Extension: Text;
        QrBase64: Text;
        SigningTime: Text;
        TotalWithVat: Decimal;
        TotalVat: Decimal;
    begin
        // Step 1: hash of the document without signature parts.
        HashInput := Builder.Build(Header, Lines, '', '');
        Bytes.Sha256OfTextUtf8(HashInput, InvoiceHash);
        InvoiceHashBase64 := Bytes.ToBase64(InvoiceHash);

        // Step 2: ECDSA over the invoice hash, in Key Vault. ZATCA verifies SHA256withECDSA over the
        // 32 hash bytes (SDK 3.0.8 SignatureValidator), so the digest Key Vault signs is SHA-256 of the hash.
        Bytes.Sha256(InvoiceHash, SigningDigest);
        KeyVault.SignDigest(KeyId, SigningDigest, SignatureDer);
        SignatureBase64 := Bytes.ToBase64(SignatureDer);

        // Steps 3 to 5: certificate digest and signed properties.
        X509.LoadFromBase64(CertificateBase64);
        SigningTime := Format(CurrentDateTime(), 0, '<Year4>-<Month,2>-<Day,2>T<Hours24,2><Filler Character,0>:<Minutes,2>:<Seconds,2>');
        SignedProperties := BuildSignedProperties(SigningTime, HexBase64Sha256(CertificateBase64), X509.IssuerName(), X509.SerialNumberDecimal());

        // Step 6: UBL extension.
        Extension := BuildExtension(InvoiceHashBase64, HexBase64Sha256(SignedProperties), SignatureBase64, CertificateBase64, SignedProperties);

        // QR code.
        X509.PublicKeyInfo(PublicKeyInfo);
        X509.CertificateSignature(CertSignature);
        Builder.CalcTotals(Header, Lines, TotalWithVat, TotalVat);
        QrBase64 := QR.Build(
            Header."Seller Name", Header."Seller VAT No.",
            Format(Header."Issue Date", 0, 9) + 'T' + Format(Header."Issue Time", 0, '<Hours24,2><Filler Character,0>:<Minutes,2>:<Seconds,2>'),
            Builder.FormatAmount(TotalWithVat), Builder.FormatAmount(TotalVat),
            InvoiceHashBase64, SignatureBase64, PublicKeyInfo, CertSignature, Header.Simplified);

        exit(Builder.Build(Header, Lines, Extension, QrBase64));
    end;

    /// <summary>ZATCA's digest form for the certificate and signed properties: Base64 of the lowercase hex SHA-256.</summary>
    procedure HexBase64Sha256(Value: Text): Text
    var
        Digest: List of [Integer];
        HexBytes: List of [Integer];
    begin
        Bytes.Sha256OfTextUtf8(Value, Digest);
        Bytes.FromTextUtf8(Bytes.ToHex(Digest), HexBytes);
        exit(Bytes.ToBase64(HexBytes));
    end;

    /// <summary>
    /// The xades:SignedProperties element as ZATCA hashes it: SDK 3.0.8 takes dom4j asXML() of the
    /// embedded element, which declares xmlns:xades on the root and xmlns:ds on each ds element and
    /// self-closes the empty ds:DigestMethod. We embed the same text minus the namespace declarations,
    /// so the validator's re-serialization equals this text. Settled in the 7 Dec 2026 sandbox spike.
    /// </summary>
    procedure BuildSignedProperties(SigningTime: Text; CertDigest: Text; IssuerName: Text; SerialNumber: Text): Text
    begin
        Writer.Reset();
        Writer.StartElement('xades:SignedProperties');
        Writer.AddNamespace('xades', XadesNsTxt);
        Writer.AddAttribute('Id', 'xadesSignedProperties');
        Writer.StartElement('xades:SignedSignatureProperties');
        Writer.Element('xades:SigningTime', SigningTime);
        Writer.StartElement('xades:SigningCertificate');
        Writer.StartElement('xades:Cert');
        Writer.StartElement('xades:CertDigest');
        Writer.StartElement('ds:DigestMethod');
        Writer.AddNamespace('ds', DsNsTxt);
        Writer.AddAttribute('Algorithm', Sha256AlgTxt);
        Writer.EndElement();
        Writer.StartElement('ds:DigestValue');
        Writer.AddNamespace('ds', DsNsTxt);
        Writer.WriteText(CertDigest);
        Writer.EndElement();
        Writer.EndElement();
        Writer.StartElement('xades:IssuerSerial');
        Writer.StartElement('ds:X509IssuerName');
        Writer.AddNamespace('ds', DsNsTxt);
        Writer.WriteText(IssuerName);
        Writer.EndElement();
        Writer.StartElement('ds:X509SerialNumber');
        Writer.AddNamespace('ds', DsNsTxt);
        Writer.WriteText(SerialNumber);
        Writer.EndElement();
        Writer.EndElement();
        Writer.EndElement();
        Writer.EndElement();
        Writer.EndElement();
        Writer.EndElement();
        exit(Writer.GetText().Replace('"></ds:DigestMethod>', '"/>'));
    end;

    local procedure BuildExtension(InvoiceDigest: Text; SignedPropertiesDigest: Text; SignatureBase64: Text; CertificateBase64: Text; SignedProperties: Text): Text
    begin
        Writer.Reset();
        Writer.StartElement('ext:UBLExtensions');
        Writer.StartElement('ext:UBLExtension');
        Writer.Element('ext:ExtensionURI', 'urn:oasis:names:specification:ubl:dsig:enveloped:xades');
        Writer.StartElement('ext:ExtensionContent');
        Writer.StartElement('sig:UBLDocumentSignatures');
        Writer.AddNamespace('sac', 'urn:oasis:names:specification:ubl:schema:xsd:SignatureAggregateComponents-2');
        Writer.AddNamespace('sbc', 'urn:oasis:names:specification:ubl:schema:xsd:SignatureBasicComponents-2');
        Writer.AddNamespace('sig', 'urn:oasis:names:specification:ubl:schema:xsd:CommonSignatureComponents-2');
        Writer.StartElement('sac:SignatureInformation');
        Writer.Element('cbc:ID', 'urn:oasis:names:specification:ubl:signature:1');
        Writer.Element('sbc:ReferencedSignatureID', 'urn:oasis:names:specification:ubl:signature:Invoice');
        Writer.StartElement('ds:Signature');
        Writer.AddNamespace('ds', DsNsTxt);
        Writer.AddAttribute('Id', 'signature');
        Writer.StartElement('ds:SignedInfo');
        EmptyWithAlgorithm('ds:CanonicalizationMethod', C14n11Txt);
        EmptyWithAlgorithm('ds:SignatureMethod', 'http://www.w3.org/2001/04/xmldsig-more#ecdsa-sha256');
        Writer.StartElement('ds:Reference');
        Writer.AddAttribute('Id', 'invoiceSignedData');
        Writer.AddAttribute('URI', '');
        Writer.StartElement('ds:Transforms');
        XPathTransform('not(//ancestor-or-self::ext:UBLExtensions)');
        XPathTransform('not(//ancestor-or-self::cac:Signature)');
        XPathTransform('not(//ancestor-or-self::cac:AdditionalDocumentReference[cbc:ID=''QR''])');
        EmptyWithAlgorithm('ds:Transform', C14n11Txt);
        Writer.EndElement();
        EmptyWithAlgorithm('ds:DigestMethod', Sha256AlgTxt);
        Writer.Element('ds:DigestValue', InvoiceDigest);
        Writer.EndElement();
        Writer.StartElement('ds:Reference');
        Writer.AddAttribute('Type', 'http://www.w3.org/2000/09/xmldsig#SignatureProperties');
        Writer.AddAttribute('URI', '#xadesSignedProperties');
        EmptyWithAlgorithm('ds:DigestMethod', Sha256AlgTxt);
        Writer.Element('ds:DigestValue', SignedPropertiesDigest);
        Writer.EndElement();
        Writer.EndElement();
        Writer.Element('ds:SignatureValue', SignatureBase64);
        Writer.StartElement('ds:KeyInfo');
        Writer.StartElement('ds:X509Data');
        Writer.Element('ds:X509Certificate', CertificateBase64);
        Writer.EndElement();
        Writer.EndElement();
        Writer.StartElement('ds:Object');
        Writer.StartElement('xades:QualifyingProperties');
        Writer.AddNamespace('xades', XadesNsTxt);
        Writer.AddAttribute('Target', 'signature');
        Writer.WriteCanonicalFragment(StripRedundantNamespaces(SignedProperties));
        Writer.EndElement();
        Writer.EndElement();
        Writer.EndElement();
        Writer.EndElement();
        Writer.EndElement();
        Writer.EndElement();
        Writer.EndElement();
        Writer.EndElement();
        exit(Writer.GetText());
    end;

    /// <summary>Inside the document the xades and ds namespaces are already declared on ancestors.</summary>
    local procedure StripRedundantNamespaces(SignedProperties: Text): Text
    begin
        exit(SignedProperties.Replace(' xmlns:xades="' + XadesNsTxt + '"', '').Replace(' xmlns:ds="' + DsNsTxt + '"', ''));
    end;

    local procedure EmptyWithAlgorithm(Name: Text; Algorithm: Text)
    begin
        Writer.StartElement(Name);
        Writer.AddAttribute('Algorithm', Algorithm);
        Writer.EndElement();
    end;

    local procedure XPathTransform(XPath: Text)
    begin
        Writer.StartElement('ds:Transform');
        Writer.AddAttribute('Algorithm', XPathAlgTxt);
        Writer.Element('ds:XPath', XPath);
        Writer.EndElement();
    end;
}
