namespace CloudIT.EInvoicing.KSA;

using CloudIT.EInvoicing.Core;

/// <summary>
/// ZATCA QR code payload: Base64 of TLV fields (1-byte tag, 1-byte length, UTF-8 value).
/// Tags 1-7 are text; tag 8 (public key) and tag 9 (CA signature, simplified invoices only)
/// are raw DER bytes. Technical guideline section 6.
/// </summary>
codeunit 70100010 "CIT ZATCA QR"
{
    Access = Public;

    var
        Bytes: Codeunit "CIT Bytes";
        FieldTooLongErr: Label 'QR code field %1 is longer than 255 bytes.', Comment = '%1 = tag number';

    procedure Build(SellerName: Text; VatNumber: Text; Timestamp: Text; TotalWithVat: Text; VatTotal: Text; InvoiceHashBase64: Text; SignatureBase64: Text; PublicKeyInfo: List of [Integer]; CertificateSignature: List of [Integer]; Simplified: Boolean): Text
    var
        Tlv: List of [Integer];
    begin
        AddText(Tlv, 1, SellerName);
        AddText(Tlv, 2, VatNumber);
        AddText(Tlv, 3, Timestamp);
        AddText(Tlv, 4, TotalWithVat);
        AddText(Tlv, 5, VatTotal);
        AddText(Tlv, 6, InvoiceHashBase64);
        AddText(Tlv, 7, SignatureBase64);
        AddBytes(Tlv, 8, PublicKeyInfo);
        if Simplified then
            AddBytes(Tlv, 9, CertificateSignature);
        exit(Bytes.ToBase64(Tlv));
    end;

    local procedure AddText(var Tlv: List of [Integer]; Tag: Integer; Value: Text)
    var
        ValueBytes: List of [Integer];
    begin
        Bytes.FromTextUtf8(Value, ValueBytes);
        AddBytes(Tlv, Tag, ValueBytes);
    end;

    local procedure AddBytes(var Tlv: List of [Integer]; Tag: Integer; ValueBytes: List of [Integer])
    begin
        if ValueBytes.Count() > 255 then
            Error(FieldTooLongErr, Tag);
        Tlv.Add(Tag);
        Tlv.Add(ValueBytes.Count());
        Bytes.Append(Tlv, ValueBytes);
    end;
}
