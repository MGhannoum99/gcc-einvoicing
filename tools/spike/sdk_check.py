"""
Offline re-implementation of ZATCA SDK 3.0.8 SignatureValidator (read from its bytecode with javap):
  1. invoice hash: C14N of the document minus UBLExtensions, cac:Signature and the QR reference
  2. ds:SignatureValue verifies as SHA256withECDSA over the 32 hash bytes (Base64-decoded hash)
  3. SignedProperties digest = Base64(hex(SHA-256(dom4j asXML() of xades:SignedProperties)))
  4. certificate digest = Base64(hex(SHA-256(Base64 certificate text)))
  5. X509IssuerName equals Java getIssuerDN().getName(); serial number equals
The sandbox /compliance/invoices does not check 2 to 5.
Usage: python3 -I tools/spike/sdk_check.py <signed.xml>...
"""
import base64
import hashlib
import sys

from cryptography import x509
from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.asymmetric import ec
from cryptography.exceptions import InvalidSignature
from lxml import etree

NS = {"ext": "urn:oasis:names:specification:ubl:schema:xsd:CommonExtensionComponents-2",
      "cac": "urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2",
      "cbc": "urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2",
      "sig": "urn:oasis:names:specification:ubl:schema:xsd:CommonSignatureComponents-2",
      "sac": "urn:oasis:names:specification:ubl:schema:xsd:SignatureAggregateComponents-2",
      "ds": "http://www.w3.org/2000/09/xmldsig#", "xades": "http://uri.etsi.org/01903/v1.3.2#"}
JAVA_DN = {"2.5.4.3": "CN", "2.5.4.10": "O", "2.5.4.11": "OU", "2.5.4.6": "C", "0.9.2342.19200300.100.1.25": "DC",
           "2.5.4.7": "L", "2.5.4.8": "ST"}


def dom4j_asxml(el, declared=()):
    """dom4j XMLWriter: declares an element's namespace only when not declared by an ancestor written
    in this call; keeps whitespace text; empty elements self-close."""
    prefix = el.prefix
    decl = ""
    scope = set(declared)
    if el.nsmap.get(prefix) and prefix not in scope:
        decl = ' xmlns:%s="%s"' % (prefix, el.nsmap[prefix]) if prefix else ' xmlns="%s"' % el.nsmap[prefix]
        scope.add(prefix)
    name = "%s:%s" % (prefix, etree.QName(el).localname) if prefix else etree.QName(el).localname
    attrs = "".join(' %s="%s"' % (k, v.replace("&", "&amp;").replace("<", "&lt;").replace('"', "&quot;"))
                    for k, v in el.attrib.items())
    esc = lambda t: (t or "").replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
    if len(el) == 0 and not el.text:
        out = "<%s%s%s/>" % (name, decl, attrs)
    else:
        out = "<%s%s%s>%s" % (name, decl, attrs, esc(el.text))
        for c in el:
            out += dom4j_asxml(c, scope) + esc(c.tail)
        out += "</%s>" % name
    return out


def hexb64(b):
    return base64.b64encode(hashlib.sha256(b).hexdigest().encode()).decode()


def check(path):
    raw = open(path, "rb").read()
    root = etree.fromstring(raw)
    one = lambda xp: root.xpath(xp, namespaces=NS)[0]
    base = "/*/ext:UBLExtensions/ext:UBLExtension/ext:ExtensionContent/sig:UBLDocumentSignatures/sac:SignatureInformation/ds:Signature"
    sig_b64 = one(base + "/ds:SignatureValue").text
    cert_b64 = one(base + "/ds:KeyInfo/ds:X509Data/ds:X509Certificate").text
    inv_digest = one(base + "/ds:SignedInfo/ds:Reference[@Id='invoiceSignedData']/ds:DigestValue").text
    sp_digest = one(base + "/ds:SignedInfo/ds:Reference[@URI='#xadesSignedProperties']/ds:DigestValue").text
    sp = one(base + "/ds:Object/xades:QualifyingProperties/xades:SignedProperties")
    cert_digest = sp.xpath(".//xades:CertDigest/ds:DigestValue", namespaces=NS)[0].text
    issuer = sp.xpath(".//ds:X509IssuerName", namespaces=NS)[0].text
    serial = sp.xpath(".//ds:X509SerialNumber", namespaces=NS)[0].text

    stripped = etree.fromstring(raw)
    for xp in ["//ext:UBLExtensions", "//cac:Signature", "//cac:AdditionalDocumentReference[cbc:ID='QR']"]:
        for n in stripped.xpath(xp, namespaces=NS):
            n.getparent().remove(n)
    inv_hash = base64.b64encode(hashlib.sha256(etree.tostring(stripped, method="c14n")).digest()).decode()

    cert = x509.load_der_x509_certificate(base64.b64decode(cert_b64))
    try:
        cert.public_key().verify(base64.b64decode(sig_b64), base64.b64decode(inv_hash), ec.ECDSA(hashes.SHA256()))
        sig_ok = True
    except InvalidSignature:
        sig_ok = False
    java_issuer = ", ".join(JAVA_DN.get(list(r)[0].oid.dotted_string, list(r)[0].oid.dotted_string) + "=" + list(r)[0].value
                            for r in reversed(cert.issuer.rdns))
    results = {
        "invoice hash": inv_hash == inv_digest,
        "signature (SHA256withECDSA over hash bytes)": sig_ok,
        "SignedProperties digest": hexb64(dom4j_asxml(sp).encode()) == sp_digest,
        "certificate digest": hexb64(cert_b64.encode()) == cert_digest,
        "issuer name": issuer.strip() == java_issuer.strip(),
        "serial number": int(serial) == cert.serial_number,
    }
    return results


if __name__ == "__main__":
    bad = 0
    for p in sys.argv[1:]:
        r = check(p)
        failed = [k for k, v in r.items() if not v]
        bad += bool(failed)
        print("%-60s %s" % (p, "PASS" if not failed else "FAIL: " + "; ".join(failed)))
    sys.exit(1 if bad else 0)
