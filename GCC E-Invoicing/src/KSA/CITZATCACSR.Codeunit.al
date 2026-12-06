namespace CloudIT.EInvoicing.KSA;

using CloudIT.EInvoicing.Core;

/// <summary>
/// Builds the PKCS#10 certificate signing request ZATCA requires (technical guideline 3.3.3),
/// signed by the EGS key in Azure Key Vault. Key Vault's own CSR feature cannot add ZATCA's
/// template-name extension or the directory-name SAN, so we encode the request ourselves.
/// </summary>
codeunit 70100011 "CIT ZATCA CSR"
{
    Access = Public;

    var
        Bytes: Codeunit "CIT Bytes";
        Der: Codeunit "CIT DER";

    /// <summary>Returns the value for the "csr" field of the compliance and renewal APIs: Base64 of the PEM text.</summary>
    procedure BuildForApi(EGSUnit: Record "CIT ZATCA EGS Unit"; VatNumber: Text; OrganizationName: Text; CommonName: Text; KeyVault: Codeunit "CIT Key Vault Client"): Text
    var
        Setup: Record "CIT ZATCA Setup";
        PublicKeyInfo: List of [Integer];
        RequestInfo: List of [Integer];
        Digest: List of [Integer];
        SignatureDer: List of [Integer];
        Csr: List of [Integer];
        PemBytes: List of [Integer];
    begin
        Setup.GetRecordOnce();
        KeyVault.GetPublicKey(EGSUnit."Key ID", PublicKeyInfo);
        BuildRequestInfo(Setup, EGSUnit, VatNumber, OrganizationName, CommonName, PublicKeyInfo, RequestInfo);
        Bytes.Sha256(RequestInfo, Digest);
        KeyVault.SignDigest(EGSUnit."Key ID", Digest, SignatureDer);
        Assemble(RequestInfo, SignatureDer, Csr);
        Bytes.FromTextUtf8(ToPem(Bytes.ToBase64(Csr)), PemBytes);
        exit(Bytes.ToBase64(PemBytes));
    end;

    procedure BuildRequestInfo(Setup: Record "CIT ZATCA Setup"; EGSUnit: Record "CIT ZATCA EGS Unit"; VatNumber: Text; OrganizationName: Text; CommonName: Text; PublicKeyInfo: List of [Integer]; var RequestInfo: List of [Integer])
    var
        Version: List of [Integer];
        Subject: List of [Integer];
        Attributes: List of [Integer];
        Content: List of [Integer];
    begin
        Der.SmallInteger(0, Version);
        BuildSubject(EGSUnit."Organization Unit", OrganizationName, CommonName, Subject);
        BuildAttributes(Setup, EGSUnit, VatNumber, Attributes);
        Bytes.Append(Content, Version);
        Bytes.Append(Content, Subject);
        Bytes.Append(Content, PublicKeyInfo);
        Bytes.Append(Content, Attributes);
        Der.Sequence(Content, RequestInfo);
    end;

    procedure Assemble(RequestInfo: List of [Integer]; SignatureDer: List of [Integer]; var Csr: List of [Integer])
    var
        AlgOid: List of [Integer];
        AlgSeq: List of [Integer];
        SigBits: List of [Integer];
        Content: List of [Integer];
    begin
        Der.ObjectIdentifier('1.2.840.10045.4.3.2', AlgOid); // ecdsa-with-SHA256
        Der.Sequence(AlgOid, AlgSeq);
        Der.BitString(SignatureDer, SigBits);
        Bytes.Append(Content, RequestInfo);
        Bytes.Append(Content, AlgSeq);
        Bytes.Append(Content, SigBits);
        Der.Sequence(Content, Csr);
    end;

    local procedure BuildSubject(OrganizationUnit: Text; OrganizationName: Text; CommonName: Text; var Subject: List of [Integer])
    var
        Rdn: List of [Integer];
        Content: List of [Integer];
    begin
        Der.Rdn('2.5.4.6', 'SA', true, Rdn); // C
        Bytes.Append(Content, Rdn);
        Der.Rdn('2.5.4.11', OrganizationUnit, false, Rdn); // OU
        Bytes.Append(Content, Rdn);
        Der.Rdn('2.5.4.10', OrganizationName, false, Rdn); // O
        Bytes.Append(Content, Rdn);
        Der.Rdn('2.5.4.3', CommonName, false, Rdn); // CN
        Bytes.Append(Content, Rdn);
        Der.Sequence(Content, Subject);
    end;

    local procedure BuildAttributes(Setup: Record "CIT ZATCA Setup"; EGSUnit: Record "CIT ZATCA EGS Unit"; VatNumber: Text; var Attributes: List of [Integer])
    var
        Extensions: List of [Integer];
        Extension: List of [Integer];
        ExtensionsSeq: List of [Integer];
        ExtensionsSet: List of [Integer];
        ExtReqOid: List of [Integer];
        Attribute: List of [Integer];
        AttributeSeq: List of [Integer];
    begin
        TemplateNameExtension(Setup.GetCertificateTemplateName(), Extension);
        Bytes.Append(Extensions, Extension);
        SubjectAltNameExtension(EGSUnit, VatNumber, Setup.Industry, Extension);
        Bytes.Append(Extensions, Extension);
        Der.Sequence(Extensions, ExtensionsSeq);
        Der.SetOf(ExtensionsSeq, ExtensionsSet);
        Der.ObjectIdentifier('1.2.840.113549.1.9.14', ExtReqOid); // extensionRequest
        Bytes.Append(Attribute, ExtReqOid);
        Bytes.Append(Attribute, ExtensionsSet);
        Der.Sequence(Attribute, AttributeSeq);
        Der.ContextConstructed(0, AttributeSeq, Attributes);
    end;

    local procedure TemplateNameExtension(TemplateName: Text; var Extension: List of [Integer])
    var
        Oid: List of [Integer];
        Value: List of [Integer];
        Octets: List of [Integer];
        Content: List of [Integer];
    begin
        Der.ObjectIdentifier('1.3.6.1.4.1.311.20.2', Oid); // Microsoft certificate template name
        Der.PrintableString(TemplateName, Value);
        Der.OctetString(Value, Octets);
        Bytes.Append(Content, Oid);
        Bytes.Append(Content, Octets);
        Der.Sequence(Content, Extension);
    end;

    local procedure SubjectAltNameExtension(EGSUnit: Record "CIT ZATCA EGS Unit"; VatNumber: Text; Industry: Text; var Extension: List of [Integer])
    var
        Rdn: List of [Integer];
        NameContent: List of [Integer];
        Name: List of [Integer];
        DirectoryName: List of [Integer];
        GeneralNames: List of [Integer];
        Octets: List of [Integer];
        Oid: List of [Integer];
        Content: List of [Integer];
    begin
        Der.Rdn('2.5.4.4', EGSUnit."Serial Number", false, Rdn); // SN
        Bytes.Append(NameContent, Rdn);
        Der.Rdn('0.9.2342.19200300.100.1.1', VatNumber, false, Rdn); // UID
        Bytes.Append(NameContent, Rdn);
        Der.Rdn('2.5.4.12', EGSUnit."Invoice Types", false, Rdn); // title
        Bytes.Append(NameContent, Rdn);
        Der.Rdn('2.5.4.26', EGSUnit.Location, false, Rdn); // registeredAddress
        Bytes.Append(NameContent, Rdn);
        Der.Rdn('2.5.4.15', Industry, false, Rdn); // businessCategory
        Bytes.Append(NameContent, Rdn);
        Der.Sequence(NameContent, Name);
        Der.ContextConstructed(4, Name, DirectoryName); // [4] directoryName (explicit: Name is a CHOICE)
        Der.Sequence(DirectoryName, GeneralNames);
        Der.OctetString(GeneralNames, Octets);
        Der.ObjectIdentifier('2.5.29.17', Oid); // subjectAltName
        Bytes.Append(Content, Oid);
        Bytes.Append(Content, Octets);
        Der.Sequence(Content, Extension);
    end;

    local procedure ToPem(Base64Der: Text): Text
    var
        Result: TextBuilder;
        LF: Text[1];
        Position: Integer;
    begin
        LF[1] := 10;
        Result.Append('-----BEGIN CERTIFICATE REQUEST-----' + LF);
        Position := 1;
        while Position <= StrLen(Base64Der) do begin
            Result.Append(CopyStr(Base64Der, Position, 64) + LF);
            Position += 64;
        end;
        Result.Append('-----END CERTIFICATE REQUEST-----');
        exit(Result.ToText());
    end;
}
