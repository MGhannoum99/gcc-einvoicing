"""
ZATCA developer-portal sandbox spike.

Builds and signs documents exactly as the AL design does ("CIT ZATCA UBL Builder",
"CIT ZATCA Signer", "CIT ZATCA QR", "CIT X509 Reader") and submits them to
/compliance/invoices with a compliance CSID.

Usage:
  python3 -I tools/spike/sandbox_spike.py <workdir> [--sig single|double] [--sp compact|wes4m] [--only NAME]
<workdir> must hold key.pem (from make_csr.py) and csid.json (the /compliance response).
Results go to <workdir>/results/. Never commit key.pem or csid.json.
"""
import argparse
import base64
import datetime
import hashlib
import json
import os
import sys
import urllib.request
import uuid

from cryptography import x509
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import ec, utils

BASE = "https://gw-fatoora.zatca.gov.sa/e-invoicing/developer-portal"
UBL = "urn:oasis:names:specification:ubl:schema:xsd:Invoice-2"
CAC = "urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2"
CBC = "urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2"
EXT = "urn:oasis:names:specification:ubl:schema:xsd:CommonExtensionComponents-2"
DS = "http://www.w3.org/2000/09/xmldsig#"
XADES = "http://uri.etsi.org/01903/v1.3.2#"
SHA256_ALG = "http://www.w3.org/2001/04/xmlenc#sha256"
C14N11 = "http://www.w3.org/2006/12/xml-c14n11"
XPATH_ALG = "http://www.w3.org/TR/1999/REC-xpath-19991116"
INITIAL_PIH = "NWZlY2ViNjZmZmM4NmYzOGQ5NTI3ODZjNmQ2OTZjNzljMmRiYzIzOWRkNGU5MWI0NjcyOWQ3M2EyN2ZiNTdlOQ=="


# ---------- "CIT Canonical Xml Writer" ----------

def esc_text(v):
    return v.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\r", "&#xD;")


def esc_attr(v):
    return (v.replace("&", "&amp;").replace("<", "&lt;").replace('"', "&quot;")
            .replace("\t", "&#x9;").replace("\n", "&#xA;").replace("\r", "&#xD;"))


class W:
    def __init__(self):
        self.out, self.open, self.pending = [], [], None

    def start(self, name, ns=None, attrs=None):
        self._flush()
        self.pending = (name, dict(ns or {}), dict(attrs or {}))
        return self

    def _flush(self):
        if not self.pending:
            return
        name, ns, attrs = self.pending
        s = "<" + name
        for p in sorted(ns):
            s += (' xmlns="%s"' % esc_attr(ns[p])) if p == "" else (' xmlns:%s="%s"' % (p, esc_attr(ns[p])))
        for a in sorted(attrs):
            s += ' %s="%s"' % (a, esc_attr(attrs[a]))
        self.out.append(s + ">")
        self.open.append(name)
        self.pending = None

    def text(self, v):
        self._flush()
        self.out.append(esc_text(v))

    def end(self):
        self._flush()
        self.out.append("</%s>" % self.open.pop())

    def el(self, name, value, attrs=None, ns=None):
        self.start(name, ns, attrs)
        self.text(value)
        self.end()

    def raw(self, frag):
        self._flush()
        self.out.append(frag)

    def get(self):
        self._flush()
        return "".join(self.out)


# ---------- "CIT ZATCA UBL Builder" ----------

def amt(v):
    return "%.2f" % round(v + 0.0, 2)


def subtotals(doc):
    subs = {}
    for ln in doc["lines"]:
        k = (ln["cat"], ln["pct"])
        subs.setdefault(k, 0.0)
        subs[k] += ln["amount"]
    return [(cat, pct, base, round(base * pct / 100 + 1e-9, 2)) for (cat, pct), base in subs.items()]


def totals(doc):
    vat = sum(s[3] for s in subtotals(doc))
    line_total = sum(ln["amount"] for ln in doc["lines"])
    return line_total, vat, line_total + vat


def build(doc, extension="", qr=""):
    w = W()
    signed = extension != ""
    w.start("Invoice", {"": UBL, "cac": CAC, "cbc": CBC, "ext": EXT})
    if signed:
        w.raw(extension)
    w.el("cbc:ProfileID", "reporting:1.0")
    w.el("cbc:ID", doc["no"])
    w.el("cbc:UUID", doc["uuid"])
    w.el("cbc:IssueDate", doc["date"])
    w.el("cbc:IssueTime", doc["time"])
    w.el("cbc:InvoiceTypeCode", doc["type"], {"name": "0200000" if doc["simplified"] else "0100000"})
    w.el("cbc:DocumentCurrencyCode", "SAR")
    w.el("cbc:TaxCurrencyCode", "SAR")
    if doc.get("billing_ref"):
        w.start("cac:BillingReference"); w.start("cac:InvoiceDocumentReference")
        w.el("cbc:ID", doc["billing_ref"]); w.end(); w.end()
    w.start("cac:AdditionalDocumentReference"); w.el("cbc:ID", "ICV"); w.el("cbc:UUID", str(doc["icv"])); w.end()
    w.start("cac:AdditionalDocumentReference"); w.el("cbc:ID", "PIH"); w.start("cac:Attachment")
    w.el("cbc:EmbeddedDocumentBinaryObject", doc["pih"], {"mimeCode": "text/plain"}); w.end(); w.end()
    if qr:
        w.start("cac:AdditionalDocumentReference"); w.el("cbc:ID", "QR"); w.start("cac:Attachment")
        w.el("cbc:EmbeddedDocumentBinaryObject", qr, {"mimeCode": "text/plain"}); w.end(); w.end()
    if signed:
        w.start("cac:Signature")
        w.el("cbc:ID", "urn:oasis:names:specification:ubl:signature:Invoice")
        w.el("cbc:SignatureMethod", "urn:oasis:names:specification:ubl:dsig:enveloped:xades")
        w.end()
    party(w, "cac:AccountingSupplierParty", doc["seller"])
    party(w, "cac:AccountingCustomerParty", doc["buyer"], buyer=True)
    if doc.get("supply_date"):
        w.start("cac:Delivery"); w.el("cbc:ActualDeliveryDate", doc["supply_date"]); w.end()
    w.start("cac:PaymentMeans"); w.el("cbc:PaymentMeansCode", "10")
    if doc.get("note"):
        w.el("cbc:InstructionNote", doc["note"])
    w.end()
    subs = subtotals(doc)
    vat = sum(s[3] for s in subs)
    w.start("cac:TaxTotal"); w.el("cbc:TaxAmount", amt(vat), {"currencyID": "SAR"}); w.end()
    w.start("cac:TaxTotal"); w.el("cbc:TaxAmount", amt(vat), {"currencyID": "SAR"})
    for cat, pct, base, v in subs:
        w.start("cac:TaxSubtotal")
        w.el("cbc:TaxableAmount", amt(base), {"currencyID": "SAR"})
        w.el("cbc:TaxAmount", amt(v), {"currencyID": "SAR"})
        tax_category(w, cat, pct)
        w.end()
    w.end()
    line_total, vat, incl = totals(doc)
    w.start("cac:LegalMonetaryTotal")
    for n, v in [("LineExtensionAmount", line_total), ("TaxExclusiveAmount", line_total), ("TaxInclusiveAmount", incl),
                 ("AllowanceTotalAmount", 0), ("PrepaidAmount", 0), ("PayableAmount", incl)]:
        w.el("cbc:" + n, amt(v), {"currencyID": "SAR"})
    w.end()
    for ln in doc["lines"]:
        w.start("cac:InvoiceLine")
        w.el("cbc:ID", str(ln["no"]))
        w.el("cbc:InvoicedQuantity", ln["qty"], {"unitCode": "PCE"})
        w.el("cbc:LineExtensionAmount", amt(ln["amount"]), {"currencyID": "SAR"})
        lvat = round(ln["amount"] * ln["pct"] / 100 + 1e-9, 2)
        w.start("cac:TaxTotal")
        w.el("cbc:TaxAmount", amt(lvat), {"currencyID": "SAR"})
        w.el("cbc:RoundingAmount", amt(ln["amount"] + lvat), {"currencyID": "SAR"})
        w.end()
        w.start("cac:Item"); w.el("cbc:Name", ln["name"])
        w.start("cac:ClassifiedTaxCategory"); w.el("cbc:ID", ln["cat"]); w.el("cbc:Percent", "%.2f" % ln["pct"])
        w.start("cac:TaxScheme"); w.el("cbc:ID", "VAT"); w.end(); w.end(); w.end()
        w.start("cac:Price"); w.el("cbc:PriceAmount", amt(ln["price"]), {"currencyID": "SAR"}); w.end()
        w.end()
    w.end()
    return w.get()


def party(w, tag, p, buyer=False):
    w.start(tag); w.start("cac:Party")
    if p.get("id"):
        w.start("cac:PartyIdentification"); w.el("cbc:ID", p["id"], {"schemeID": p["scheme"]}); w.end()
    if p.get("street") or p.get("city"):
        w.start("cac:PostalAddress")
        for n, k in [("StreetName", "street"), ("BuildingNumber", "building"), ("PlotIdentification", "additional"),
                     ("CitySubdivisionName", "district"), ("CityName", "city"), ("PostalZone", "postal")]:
            if p.get(k):
                w.el("cbc:" + n, p[k])
        w.start("cac:Country"); w.el("cbc:IdentificationCode", "SA"); w.end()
        w.end()
    w.start("cac:PartyTaxScheme")
    if p.get("vat"):
        w.el("cbc:CompanyID", p["vat"])
    w.start("cac:TaxScheme"); w.el("cbc:ID", "VAT"); w.end(); w.end()
    if p.get("name"):
        w.start("cac:PartyLegalEntity"); w.el("cbc:RegistrationName", p["name"]); w.end()
    w.end(); w.end()


def tax_category(w, cat, pct):
    w.start("cac:TaxCategory")
    w.el("cbc:ID", cat, {"schemeAgencyID": "6", "schemeID": "UN/ECE 5305"})
    w.el("cbc:Percent", "%.2f" % pct)
    w.start("cac:TaxScheme"); w.el("cbc:ID", "VAT", {"schemeAgencyID": "6", "schemeID": "UN/ECE 5153"}); w.end()
    w.end()


# ---------- "CIT X509 Reader" ----------

NAMES = {"2.5.4.3": "CN", "2.5.4.10": "O", "2.5.4.11": "OU", "2.5.4.6": "C", "0.9.2342.19200300.100.1.25": "DC"}


def issuer_name(cert):
    parts = []
    for rdn in cert.issuer.rdns:
        a = list(rdn)[0]
        parts.append(NAMES.get(a.oid.dotted_string, "OID." + a.oid.dotted_string) + "=" + a.value)
    return ", ".join(reversed(parts))


# ---------- "CIT ZATCA Signer" ----------

def hex_b64_sha256(text):
    return base64.b64encode(hashlib.sha256(text.encode()).hexdigest().encode()).decode()


def signed_properties_compact(signing_time, cert_digest, issuer, serial):
    """Current AL BuildSignedProperties: canonical, xmlns:ds on each ds element."""
    w = W()
    w.start("xades:SignedProperties", {"xades": XADES}, {"Id": "xadesSignedProperties"})
    w.start("xades:SignedSignatureProperties")
    w.el("xades:SigningTime", signing_time)
    w.start("xades:SigningCertificate"); w.start("xades:Cert"); w.start("xades:CertDigest")
    w.start("ds:DigestMethod", {"ds": DS}, {"Algorithm": SHA256_ALG}); w.end()
    w.el("ds:DigestValue", cert_digest, ns={"ds": DS})
    w.end()
    w.start("xades:IssuerSerial")
    w.el("ds:X509IssuerName", issuer, ns={"ds": DS})
    w.el("ds:X509SerialNumber", serial, ns={"ds": DS})
    w.end(); w.end(); w.end(); w.end(); w.end()
    return w.get()


def signed_properties_sdk(signing_time, cert_digest, issuer, serial):
    """What ZATCA SDK 3.0.8 SignatureValidator hashes for the compact embedded element: dom4j
    Element.asXML() of xades:SignedProperties. dom4j declares xmlns:xades on the root and xmlns:ds
    on each ds element (no ancestor declares it inside the subtree) and self-closes empty elements."""
    return signed_properties_compact(signing_time, cert_digest, issuer, serial).replace(
        '"></ds:DigestMethod>', '"/>')


def strip_ns(sp):
    return sp.replace(' xmlns:xades="%s"' % XADES, "").replace(' xmlns:ds="%s"' % DS, "")


WES4M_FOR_SIGNING = """<xades:SignedProperties xmlns:xades="http://uri.etsi.org/01903/v1.3.2#" Id="xadesSignedProperties">
                                    <xades:SignedSignatureProperties>
                                        <xades:SigningTime>{t}</xades:SigningTime>
                                        <xades:SigningCertificate>
                                            <xades:Cert>
                                                <xades:CertDigest>
                                                    <ds:DigestMethod xmlns:ds="http://www.w3.org/2000/09/xmldsig#" Algorithm="http://www.w3.org/2001/04/xmlenc#sha256"/>
                                                    <ds:DigestValue xmlns:ds="http://www.w3.org/2000/09/xmldsig#">{d}</ds:DigestValue>
                                                </xades:CertDigest>
                                                <xades:IssuerSerial>
                                                    <ds:X509IssuerName xmlns:ds="http://www.w3.org/2000/09/xmldsig#">{i}</ds:X509IssuerName>
                                                    <ds:X509SerialNumber xmlns:ds="http://www.w3.org/2000/09/xmldsig#">{s}</ds:X509SerialNumber>
                                                </xades:IssuerSerial>
                                            </xades:Cert>
                                        </xades:SigningCertificate>
                                    </xades:SignedSignatureProperties>
                                </xades:SignedProperties>"""

# As embedded in the document by wes4m after its indentation fix (4 spaces less than the signing form).
WES4M_EMBEDDED = """<xades:SignedProperties Id="xadesSignedProperties">
                                    <xades:SignedSignatureProperties>
                                        <xades:SigningTime>{t}</xades:SigningTime>
                                        <xades:SigningCertificate>
                                            <xades:Cert>
                                                <xades:CertDigest>
                                                    <ds:DigestMethod Algorithm="http://www.w3.org/2001/04/xmlenc#sha256"></ds:DigestMethod>
                                                    <ds:DigestValue>{d}</ds:DigestValue>
                                                </xades:CertDigest>
                                                <xades:IssuerSerial>
                                                    <ds:X509IssuerName>{i}</ds:X509IssuerName>
                                                    <ds:X509SerialNumber>{s}</ds:X509SerialNumber>
                                                </xades:IssuerSerial>
                                            </xades:Cert>
                                        </xades:SigningCertificate>
                                    </xades:SignedSignatureProperties>
                                </xades:SignedProperties>"""


def extension(inv_digest, sp_digest, sig_b64, cert_b64, sp_embedded):
    w = W()
    w.start("ext:UBLExtensions"); w.start("ext:UBLExtension")
    w.el("ext:ExtensionURI", "urn:oasis:names:specification:ubl:dsig:enveloped:xades")
    w.start("ext:ExtensionContent")
    w.start("sig:UBLDocumentSignatures", {
        "sac": "urn:oasis:names:specification:ubl:schema:xsd:SignatureAggregateComponents-2",
        "sbc": "urn:oasis:names:specification:ubl:schema:xsd:SignatureBasicComponents-2",
        "sig": "urn:oasis:names:specification:ubl:schema:xsd:CommonSignatureComponents-2"})
    w.start("sac:SignatureInformation")
    w.el("cbc:ID", "urn:oasis:names:specification:ubl:signature:1")
    w.el("sbc:ReferencedSignatureID", "urn:oasis:names:specification:ubl:signature:Invoice")
    w.start("ds:Signature", {"ds": DS}, {"Id": "signature"})
    w.start("ds:SignedInfo")
    w.start("ds:CanonicalizationMethod", attrs={"Algorithm": C14N11}); w.end()
    w.start("ds:SignatureMethod", attrs={"Algorithm": "http://www.w3.org/2001/04/xmldsig-more#ecdsa-sha256"}); w.end()
    w.start("ds:Reference", attrs={"Id": "invoiceSignedData", "URI": ""})
    w.start("ds:Transforms")
    for xp in ["not(//ancestor-or-self::ext:UBLExtensions)", "not(//ancestor-or-self::cac:Signature)",
               "not(//ancestor-or-self::cac:AdditionalDocumentReference[cbc:ID='QR'])"]:
        w.start("ds:Transform", attrs={"Algorithm": XPATH_ALG}); w.el("ds:XPath", xp); w.end()
    w.start("ds:Transform", attrs={"Algorithm": C14N11}); w.end()
    w.end()
    w.start("ds:DigestMethod", attrs={"Algorithm": SHA256_ALG}); w.end()
    w.el("ds:DigestValue", inv_digest)
    w.end()
    w.start("ds:Reference", attrs={"Type": "http://www.w3.org/2000/09/xmldsig#SignatureProperties", "URI": "#xadesSignedProperties"})
    w.start("ds:DigestMethod", attrs={"Algorithm": SHA256_ALG}); w.end()
    w.el("ds:DigestValue", sp_digest)
    w.end(); w.end()
    w.el("ds:SignatureValue", sig_b64)
    w.start("ds:KeyInfo"); w.start("ds:X509Data"); w.el("ds:X509Certificate", cert_b64); w.end(); w.end()
    w.start("ds:Object"); w.start("xades:QualifyingProperties", {"xades": XADES}, {"Target": "signature"})
    w.raw(sp_embedded)
    w.end(); w.end()
    w.end(); w.end(); w.end(); w.end(); w.end(); w.end()
    return w.get()


def qr(fields):
    out = b""
    for tag, v in fields:
        v = v.encode() if isinstance(v, str) else v
        assert len(v) <= 255
        out += bytes([tag, len(v)]) + v
    return base64.b64encode(out).decode()


def sign(doc, key, cert_b64, sig_mode, sp_mode):
    cert = x509.load_der_x509_certificate(base64.b64decode(cert_b64))
    hash_input = build(doc)
    inv_hash = hashlib.sha256(hash_input.encode()).digest()
    inv_hash_b64 = base64.b64encode(inv_hash).decode()
    # single: ECDSA over the invoice hash as the digest (Key Vault SignDigest with the hash).
    # double: SHA256withECDSA over the hash bytes (Key Vault SignDigest with SHA-256 of the hash).
    digest = inv_hash if sig_mode == "single" else hashlib.sha256(inv_hash).digest()
    sig_der = key.sign(digest, ec.ECDSA(utils.Prehashed(hashes.SHA256())))
    sig_b64 = base64.b64encode(sig_der).decode()
    t = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%S")
    args = dict(t=t, d=hex_b64_sha256(cert_b64), i=issuer_name(cert), s=str(cert.serial_number))
    if sp_mode == "compact":
        sp_hashed = signed_properties_compact(args["t"], args["d"], args["i"], args["s"])
        sp_embedded = strip_ns(sp_hashed)
    elif sp_mode == "sdk":
        sp_hashed = signed_properties_sdk(args["t"], args["d"], args["i"], args["s"])
        sp_embedded = strip_ns(sp_hashed)
    else:
        sp_hashed = WES4M_FOR_SIGNING.format(**args)
        sp_embedded = WES4M_EMBEDDED.format(**args)
    ext = extension(inv_hash_b64, hex_b64_sha256(sp_hashed), sig_b64, cert_b64, sp_embedded)
    _, vat, incl = totals(doc)
    spki = cert.public_key().public_bytes(serialization.Encoding.DER, serialization.PublicFormat.SubjectPublicKeyInfo)
    fields = [(1, doc["seller"]["name"]), (2, doc["seller"]["vat"]), (3, doc["date"] + "T" + doc["time"]),
              (4, amt(incl)), (5, amt(vat)), (6, inv_hash_b64), (7, sig_b64), (8, spki)]
    if doc["simplified"]:
        fields.append((9, cert.signature))
    signed = build(doc, ext, qr(fields))
    return signed, inv_hash_b64


# ---------- test documents ----------

SELLER = dict(name="Cloud IT Service Test", vat="399999999900003", id="1010010000", scheme="CRN",
              street="Prince Sultan", building="2322", additional="2223", district="Al-Murabba",
              city="Riyadh", postal="23333")
BUYER = dict(name="Fatoora Samples LTD", vat="399999999800003", street="Salah Al-Din", building="1111",
             district="Al-Murooj", city="Riyadh", postal="12222")


def documents():
    now = datetime.datetime.now(datetime.timezone(datetime.timedelta(hours=3)))
    date, time = now.strftime("%Y-%m-%d"), now.strftime("%H:%M:%S")
    lines = [dict(no=1, name="Business Central licence & setup", qty="2.000000", price=50.0, amount=100.0, cat="S", pct=15.0),
             dict(no=2, name="دعم فني", qty="1.000000", price=20.0, amount=20.0, cat="S", pct=15.0)]
    out = []
    for simplified in (False, True):
        for code, label in (("388", "invoice"), ("381", "credit"), ("383", "debit")):
            d = dict(no="SPK-%s-%s" % ("S" if simplified else "T", code), uuid=str(uuid.uuid4()), date=date, time=time,
                     type=code, simplified=simplified, seller=SELLER, buyer={} if simplified else BUYER,
                     lines=lines, supply_date=None if simplified else date)
            if simplified:
                d["buyer"] = dict(name="Walk-in customer")
            if code != "388":
                d["billing_ref"] = "SPK-%s-388" % ("S" if simplified else "T")
                d["note"] = "Returned items" if code == "381" else "Price adjustment"
            out.append(("%s-%s" % ("simplified" if simplified else "standard", label), d))
    return out


def post(path, body, token, secret):
    req = urllib.request.Request(BASE + path, data=json.dumps(body).encode(), method="POST", headers={
        "Accept": "application/json", "Accept-Language": "en", "Accept-Version": "V2",
        "Content-Type": "application/json", "User-Agent": "gcc-einvoicing-spike/1.0",
        "Authorization": "Basic " + base64.b64encode(("%s:%s" % (token, secret)).encode()).decode()})
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            return r.status, json.loads(r.read() or b"{}")
    except urllib.error.HTTPError as e:
        txt = e.read()
        try:
            return e.code, json.loads(txt)
        except ValueError:
            return e.code, {"raw": txt.decode(errors="replace")}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("workdir")
    ap.add_argument("--sig", default="single", choices=["single", "double"])
    ap.add_argument("--sp", default="compact", choices=["compact", "wes4m", "sdk"])
    ap.add_argument("--only")
    a = ap.parse_args()
    key = serialization.load_pem_private_key(open(os.path.join(a.workdir, "key.pem"), "rb").read(), None)
    csid = json.load(open(os.path.join(a.workdir, "csid.json")))
    token, secret = csid["binarySecurityToken"], csid["secret"]
    cert_b64 = base64.b64decode(token).decode()
    resdir = os.path.join(a.workdir, "results", "%s-%s" % (a.sig, a.sp))
    os.makedirs(resdir, exist_ok=True)
    pih, icv = INITIAL_PIH, 0
    for name, doc in documents():
        if a.only and a.only != name:
            continue
        icv += 1
        doc["icv"], doc["pih"] = icv, pih
        xml, h = sign(doc, key, cert_b64, a.sig, a.sp)
        open(os.path.join(resdir, name + ".xml"), "w").write(xml)
        status, resp = post("/compliance/invoices", {"invoiceHash": h, "uuid": doc["uuid"],
                                                     "invoice": base64.b64encode(xml.encode()).decode()}, token, secret)
        json.dump(resp, open(os.path.join(resdir, name + ".json"), "w"), indent=1, ensure_ascii=False)
        vr = resp.get("validationResults") or {}
        print("%-20s HTTP %s %s / %s" % (name, status, resp.get("reportingStatus") or resp.get("clearanceStatus"),
                                         vr.get("status")))
        for m in (vr.get("warningMessages") or []) + (vr.get("errorMessages") or []):
            print("    %s %s: %s" % (m.get("type"), m.get("code"), m.get("message")))
        pih = h


if __name__ == "__main__":
    sys.exit(main())
