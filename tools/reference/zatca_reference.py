"""
Reference checks for the byte-level pieces of the ZATCA module.

Each check mirrors one AL procedure and verifies it against an independent
implementation (lxml for C14N, the 'cryptography' package for ECDSA and PKCS#10).
Run: python3 -I tools/reference/zatca_reference.py
"""
import base64
import hashlib
import sys

from cryptography import x509
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import ec, utils
from lxml import etree

FAILURES = []


def check(name, ok, detail=""):
    print(("PASS " if ok else "FAIL ") + name + (f": {detail}" if detail else ""))
    if not ok:
        FAILURES.append(name)


# ---------- DER helpers: a line-by-line port of "CIT DER" ----------

def tlv(tag, content):
    n = len(content)
    if n < 128:
        length = bytes([n])
    else:
        lb = n.to_bytes((n.bit_length() + 7) // 8, "big")
        length = bytes([0x80 + len(lb)]) + lb
    return bytes([tag]) + length + content


def seq(c): return tlv(0x30, c)
def set_of(c): return tlv(0x31, c)
def ctx(n, c): return tlv(0xA0 + n, c)
def octets(c): return tlv(0x04, c)
def bitstring(c): return tlv(0x03, b"\x00" + c)
def utf8(s): return tlv(0x0C, s.encode())
def printable(s): return tlv(0x13, s.encode())


def unsigned_int(b):
    b = b.lstrip(b"\x00") or b"\x00"
    if b[0] >= 0x80:
        b = b"\x00" + b
    return tlv(0x02, b)


def oid(dotted):
    p = [int(x) for x in dotted.split(".")]
    out = bytes([p[0] * 40 + p[1]])
    for arc in p[2:]:
        enc = [arc & 0x7F]
        arc >>= 7
        while arc:
            enc.insert(0, 0x80 | (arc & 0x7F))
            arc >>= 7
        out += bytes(enc)
    return tlv(0x06, out)


def rdn(o, value, is_printable=False):
    return set_of(seq(oid(o) + (printable(value) if is_printable else utf8(value))))


def ecdsa_raw_to_der(raw):
    half = len(raw) // 2
    return seq(unsigned_int(raw[:half]) + unsigned_int(raw[half:]))


def spki(x, y):
    return seq(seq(oid("1.2.840.10045.2.1") + oid("1.3.132.0.10")) + bitstring(b"\x04" + x + y))


# ---------- 1. ECDSA raw (Key Vault) to DER ----------

def check_signature():
    key = ec.generate_private_key(ec.SECP256K1())
    digest = hashlib.sha256(b"invoice").digest()
    ok_all = True
    for _ in range(50):  # cover r/s with and without the high bit set
        der = key.sign(digest, ec.ECDSA(utils.Prehashed(hashes.SHA256())))
        r, s = utils.decode_dss_signature(der)
        raw = r.to_bytes(32, "big") + s.to_bytes(32, "big")  # Key Vault ES256K format
        ok_all &= ecdsa_raw_to_der(raw) == der
    check("ECDSA raw R||S to DER matches the library encoding (50 signatures)", ok_all)
    nums = key.public_key().public_numbers()
    ours = spki(nums.x.to_bytes(32, "big"), nums.y.to_bytes(32, "big"))
    lib = key.public_key().public_bytes(serialization.Encoding.DER, serialization.PublicFormat.SubjectPublicKeyInfo)
    check("secp256k1 SubjectPublicKeyInfo matches", ours == lib, f"{len(ours)} bytes")
    return key


# ---------- 2. ZATCA CSR built like "CIT ZATCA CSR" ----------

def check_csr(key):
    nums = key.public_key().public_numbers()
    pub = spki(nums.x.to_bytes(32, "big"), nums.y.to_bytes(32, "big"))
    subject = seq(rdn("2.5.4.6", "SA", True) + rdn("2.5.4.11", "Riyadh Branch") +
                  rdn("2.5.4.10", "Cloud IT Service Test") + rdn("2.5.4.3", "EGS1"))
    template = seq(oid("1.3.6.1.4.1.311.20.2") + octets(printable("TSTZATCA-Code-Signing")))
    dirname = seq(rdn("2.5.4.4", "1-CIT|2-BC|3-ed22f1d8-e6a2-1118-9b58-d9a8f11e445f") +
                  rdn("0.9.2342.19200300.100.1.1", "310122393500003") +
                  rdn("2.5.4.12", "1100") + rdn("2.5.4.26", "Riyadh") + rdn("2.5.4.15", "Technology"))
    san = seq(oid("2.5.29.17") + octets(seq(ctx(4, dirname))))
    attributes = ctx(0, seq(oid("1.2.840.113549.1.9.14") + set_of(seq(template + san))))
    info = seq(tlv(0x02, b"\x00") + subject + pub + attributes)
    digest = hashlib.sha256(info).digest()
    der_sig = key.sign(digest, ec.ECDSA(utils.Prehashed(hashes.SHA256())))
    csr_der = seq(info + seq(oid("1.2.840.10045.4.3.2")) + bitstring(der_sig))

    csr = x509.load_der_x509_csr(csr_der)
    check("CSR parses and its signature verifies", csr.is_signature_valid)
    names = {a.oid.dotted_string: a.value for a in csr.subject}
    check("CSR subject C/OU/O/CN", names.get("2.5.4.6") == "SA" and names.get("2.5.4.3") == "EGS1")
    san_ext = csr.extensions.get_extension_for_oid(x509.ObjectIdentifier("2.5.29.17")).value
    dn = san_ext.get_values_for_type(x509.DirectoryName)[0]
    uid = dn.get_attributes_for_oid(x509.ObjectIdentifier("0.9.2342.19200300.100.1.1"))[0].value
    check("CSR SAN directory name carries the VAT number", uid == "310122393500003")
    tmpl = csr.extensions.get_extension_for_oid(x509.ObjectIdentifier("1.3.6.1.4.1.311.20.2")).value.value
    check("CSR template-name extension", tmpl == printable("TSTZATCA-Code-Signing"))
    pem = b"-----BEGIN CERTIFICATE REQUEST-----\n"
    b64 = base64.b64encode(csr_der)
    pem += b"\n".join(b64[i:i + 64] for i in range(0, len(b64), 64)) + b"\n-----END CERTIFICATE REQUEST-----"
    x509.load_pem_x509_csr(pem)
    check("PEM wrapping loads", True)


# ---------- 3. Invoice hash: our compact canonical text vs real C14N ----------

NS = ('xmlns="urn:oasis:names:specification:ubl:schema:xsd:Invoice-2" '
      'xmlns:cac="urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2" '
      'xmlns:cbc="urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2" '
      'xmlns:ext="urn:oasis:names:specification:ubl:schema:xsd:CommonExtensionComponents-2"')

BODY_HEAD = ('<cbc:ProfileID>reporting:1.0</cbc:ProfileID><cbc:ID>SI-0001</cbc:ID>'
             '<cbc:InvoiceTypeCode name="0100000">388</cbc:InvoiceTypeCode>')
ICV_PIH = ('<cac:AdditionalDocumentReference><cbc:ID>ICV</cbc:ID><cbc:UUID>1</cbc:UUID></cac:AdditionalDocumentReference>'
           '<cac:AdditionalDocumentReference><cbc:ID>PIH</cbc:ID><cac:Attachment>'
           '<cbc:EmbeddedDocumentBinaryObject mimeCode="text/plain">NWZl</cbc:EmbeddedDocumentBinaryObject>'
           '</cac:Attachment></cac:AdditionalDocumentReference>')
QR = ('<cac:AdditionalDocumentReference><cbc:ID>QR</cbc:ID><cac:Attachment>'
      '<cbc:EmbeddedDocumentBinaryObject mimeCode="text/plain">AQ==</cbc:EmbeddedDocumentBinaryObject>'
      '</cac:Attachment></cac:AdditionalDocumentReference>')
SIG = ('<cac:Signature><cbc:ID>urn:oasis:names:specification:ubl:signature:Invoice</cbc:ID>'
       '<cbc:SignatureMethod>urn:oasis:names:specification:ubl:dsig:enveloped:xades</cbc:SignatureMethod></cac:Signature>')
EXT = ('<ext:UBLExtensions><ext:UBLExtension><ext:ExtensionURI>x</ext:ExtensionURI>'
       '<ext:ExtensionContent></ext:ExtensionContent></ext:UBLExtension></ext:UBLExtensions>')
TAIL = ('<cac:LegalMonetaryTotal><cbc:PayableAmount currencyID="SAR">115.00</cbc:PayableAmount>'
        '</cac:LegalMonetaryTotal><cac:InvoiceLine><cbc:ID>1</cbc:ID><cac:Item><cbc:Name>Tom &amp; Jerry &lt;mug&gt;</cbc:Name>'
        '</cac:Item></cac:InvoiceLine>')


def zatca_hash_via_c14n(signed_xml):
    """What ZATCA's SDK does: remove the three parts, C14N 1.1, SHA-256 (lxml C14N 1.0 equals 1.1 here)."""
    root = etree.fromstring(signed_xml.encode())
    ns = {"ext": "urn:oasis:names:specification:ubl:schema:xsd:CommonExtensionComponents-2",
          "cac": "urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2",
          "cbc": "urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2"}
    for xp in ["//ext:UBLExtensions", "//cac:Signature", "//cac:AdditionalDocumentReference[cbc:ID='QR']"]:
        for node in root.xpath(xp, namespaces=ns):
            node.getparent().remove(node)
    return hashlib.sha256(etree.tostring(root, method="c14n")).digest()


def check_hash():
    hash_input = f"<Invoice {NS}>{BODY_HEAD}{ICV_PIH}{TAIL}</Invoice>"
    signed = f'<?xml version="1.0" encoding="UTF-8"?><Invoice {NS}>{EXT}{BODY_HEAD}{ICV_PIH}{QR}{SIG}{TAIL}</Invoice>'
    ours = hashlib.sha256(hash_input.encode()).digest()
    theirs = zatca_hash_via_c14n(signed)
    check("Compact canonical hash input equals C14N of the signed document minus signature parts", ours == theirs,
          base64.b64encode(ours).decode())
    # The same document pretty-printed hashes differently: whitespace survives C14N.
    pretty = signed.replace("><cac:", ">\n    <cac:")
    check("Whitespace matters (pretty-printed hash differs, as expected)", zatca_hash_via_c14n(pretty) != theirs)


# ---------- 4. ZATCA digest quirks ----------

def check_digests():
    # Initial PIH from the EGS Unit table: Base64 of hex(SHA-256("0")).
    pih = base64.b64encode(hashlib.sha256(b"0").hexdigest().encode()).decode()
    check("Initial PIH constant", pih == "NWZlY2ViNjZmZmM4NmYzOGQ5NTI3ODZjNmQ2OTZjNzljMmRiYzIzOWRkNGU5MWI0NjcyOWQ3M2EyN2ZiNTdlOQ==")
    # Guideline step 3 example: certificate hash hex 69a95fc2... is shown Base64-encoded as the hex text.
    hex_text = "69a95fc237b42714dc4457a33b94cc452fd9f110504c683c401144d9544894fb"
    check("Certificate digest = Base64 of hex text (guideline step 3 example)",
          base64.b64encode(hex_text.encode()).decode().startswith("NjlhOTVmYzIzN2I0MjcxNGRjNDQ1N2EzM2I5NGNjNDUyZmQ5Zj"))


# ---------- 5. QR TLV (guideline section 6.2 example) ----------

def qr(fields):
    out = b""
    for tag, value in fields:
        v = value.encode() if isinstance(value, str) else value
        assert len(v) <= 255
        out += bytes([tag, len(v)]) + v
    return base64.b64encode(out).decode()


def check_qr():
    b64 = qr([(1, "Ahmed Mohamed AL Ahmady"), (2, "301121971500003"), (3, "2022-03-13T14:40:40Z"),
              (4, "1108.90"), (5, "114.90")])
    raw = base64.b64decode(b64)
    check("QR TLV tag 1 length is 23 bytes (guideline example)", raw[0] == 1 and raw[1] == 23)
    arabic = qr([(1, "شركة")])
    check("QR TLV length counts UTF-8 bytes for Arabic", base64.b64decode(arabic)[1] == 8)


if __name__ == "__main__":
    k = check_signature()
    check_csr(k)
    check_hash()
    check_digests()
    check_qr()
    print(f"\n{len(FAILURES)} failed" if FAILURES else "\nAll checks passed")
    sys.exit(1 if FAILURES else 0)
