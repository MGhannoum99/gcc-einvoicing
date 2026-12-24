"""Reference PINT AE builder that mirrors "CIS UAE PINT Builder" (AL) element by element.

Run it to write sample documents, then validate them with the official PINT AE schematron
(see tools/reference/README-uae.md). Keep this file in step with the AL builder: when the AL
output changes, change it here first and re-run the schematron.
"""
import sys
from decimal import Decimal, ROUND_HALF_UP
from xml.sax.saxutils import escape

CUSTOMIZATION_ID = "urn:peppol:pint:billing-1@ae-1"
PROFILE_ID = "urn:peppol:bis:billing"
NS_INV = "urn:oasis:names:specification:ubl:schema:xsd:Invoice-2"
NS_CN = "urn:oasis:names:specification:ubl:schema:xsd:CreditNote-2"
NS_CAC = "urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2"
NS_CBC = "urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2"


def r2(v):
    return Decimal(v).quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)


def amt(v):
    """Same as AL Format(Amount, 0, 9) after rounding: plain decimal, no thousands separator."""
    d = r2(v)
    s = format(d, "f")
    if "." in s:
        s = s.rstrip("0").rstrip(".")
    return s


def num(v):
    s = format(Decimal(str(v)), "f")
    if "." in s:
        s = s.rstrip("0").rstrip(".")
    return s


class W:
    def __init__(self):
        self.parts = []

    def open(self, tag, attrs=""):
        self.parts.append(f"<{tag}{attrs}>")

    def close(self, tag):
        self.parts.append(f"</{tag}>")

    def el(self, tag, value, attrs=""):
        self.parts.append(f"<{tag}{attrs}>{escape(str(value))}</{tag}>")

    def amount(self, tag, value, cur):
        self.el(tag, amt(value), f' currencyID="{cur}"')

    def text(self):
        return "".join(self.parts)


def party(w, p):
    w.open("cac:Party")
    w.el("cbc:EndpointID", p["endpoint"], ' schemeID="0235"')
    w.open("cac:PostalAddress")
    w.el("cbc:StreetName", p["street"])
    w.el("cbc:CityName", p["city"])
    if p.get("postcode"):
        w.el("cbc:PostalZone", p["postcode"])
    if p.get("subdivision"):
        w.el("cbc:CountrySubentity", p["subdivision"])
    w.open("cac:Country")
    w.el("cbc:IdentificationCode", p["country"])
    w.close("cac:Country")
    w.close("cac:PostalAddress")
    if p.get("trn"):
        w.open("cac:PartyTaxScheme")
        w.el("cbc:CompanyID", p["trn"])
        w.open("cac:TaxScheme")
        w.el("cbc:ID", "VAT")
        w.close("cac:TaxScheme")
        w.close("cac:PartyTaxScheme")
    w.open("cac:PartyLegalEntity")
    w.el("cbc:RegistrationName", p["name"])
    if p.get("legal_id"):
        attrs = f' schemeAgencyID="{p["legal_type"]}"'
        if p["legal_type"] == "TL":
            attrs += f' schemeAgencyName="{escape(p["legal_authority"])}"'
        elif p["legal_type"] == "PAS":
            attrs += f' schemeAgencyName="{escape(p["passport_country"])}"'
        w.el("cbc:CompanyID", p["legal_id"], attrs)
    w.close("cac:PartyLegalEntity")
    w.close("cac:Party")


def tax_category(w, tag, cat, pct, exemption_code="", exemption_reason=""):
    w.open(tag)
    w.el("cbc:ID", cat)
    if cat not in ("E", "O"):
        w.el("cbc:Percent", num(pct))
    if exemption_code:
        w.el("cbc:TaxExemptionReasonCode", exemption_code)
    if exemption_reason:
        w.el("cbc:TaxExemptionReason", exemption_reason)
    w.open("cac:TaxScheme")
    w.el("cbc:ID", "VAT")
    w.close("cac:TaxScheme")
    w.close(tag)


def aed_total_incl_vat(doc):
    rate = Decimal(str(doc["rate"]))
    return sum(r2((r2(l["net"]) + r2(l["vat"])) * rate) for l in doc["lines"])


def build(doc):
    credit = doc["type_code"] in ("381", "81")
    root = "CreditNote" if credit else "Invoice"
    line_tag = "cac:CreditNoteLine" if credit else "cac:InvoiceLine"
    qty_tag = "cbc:CreditedQuantity" if credit else "cbc:InvoicedQuantity"
    cur = doc["currency"]
    w = W()
    w.open(root, f' xmlns="{NS_CN if credit else NS_INV}" xmlns:cac="{NS_CAC}" xmlns:cbc="{NS_CBC}"')
    w.el("cbc:CustomizationID", CUSTOMIZATION_ID)
    w.el("cbc:ProfileID", PROFILE_ID)
    w.el("cbc:ProfileExecutionID", doc["transaction_type"])
    w.el("cbc:ID", doc["no"])
    w.el("cbc:UUID", doc["uuid"])
    w.el("cbc:IssueDate", doc["issue_date"])
    if not credit and doc.get("due_date"):
        w.el("cbc:DueDate", doc["due_date"])
    w.el("cbc:CreditNoteTypeCode" if credit else "cbc:InvoiceTypeCode", doc["type_code"])
    w.el("cbc:DocumentCurrencyCode", cur)
    if cur != "AED":
        w.el("cbc:TaxCurrencyCode", "AED")
    if doc.get("buyer_reference"):
        w.el("cbc:BuyerReference", doc["buyer_reference"])
    if doc.get("period_start") or doc.get("period_end"):
        w.open("cac:InvoicePeriod")
        if doc.get("period_start"):
            w.el("cbc:StartDate", doc["period_start"])
        if doc.get("period_end"):
            w.el("cbc:EndDate", doc["period_end"])
        w.close("cac:InvoicePeriod")
    if credit and doc.get("credit_reason"):
        w.open("cac:DiscrepancyResponse")
        w.el("cbc:ResponseCode", doc["credit_reason"])
        w.close("cac:DiscrepancyResponse")
    if credit and doc.get("billing_ref"):
        w.open("cac:BillingReference")
        w.open("cac:InvoiceDocumentReference")
        w.el("cbc:ID", doc["billing_ref"])
        if doc.get("billing_ref_date"):
            w.el("cbc:IssueDate", doc["billing_ref_date"])
        w.close("cac:InvoiceDocumentReference")
        w.close("cac:BillingReference")
    if cur != "AED":
        # BTAE-20: total with VAT in AED, required for foreign-currency documents (ibr-175-ae).
        w.open("cac:AdditionalDocumentReference")
        w.el("cbc:ID", "AED")
        w.el("cbc:DocumentTypeCode", "aedtotal-incl-vat")
        w.el("cbc:DocumentDescription", "AED " + amt(aed_total_incl_vat(doc)))
        w.close("cac:AdditionalDocumentReference")
    w.open("cac:AccountingSupplierParty")
    party(w, doc["seller"])
    w.close("cac:AccountingSupplierParty")
    w.open("cac:AccountingCustomerParty")
    party(w, doc["buyer"])
    w.close("cac:AccountingCustomerParty")
    for tag, key in (("cac:BuyerCustomerParty", "beneficiary_id"), ("cac:SellerSupplierParty", "principal_id")):
        if doc.get(key):
            w.open(tag)
            w.open("cac:Party")
            w.open("cac:PartyIdentification")
            w.el("cbc:ID", doc[key])
            w.close("cac:PartyIdentification")
            w.close("cac:Party")
            w.close(tag)
    if doc.get("delivery"):
        d = doc["delivery"]
        w.open("cac:Delivery")
        w.open("cac:DeliveryLocation")
        w.open("cac:Address")
        w.el("cbc:StreetName", d["street"])
        w.el("cbc:CityName", d["city"])
        w.el("cbc:CountrySubentity", d["subdivision"])
        w.open("cac:Country")
        w.el("cbc:IdentificationCode", d["country"])
        w.close("cac:Country")
        w.close("cac:Address")
        w.close("cac:DeliveryLocation")
        w.close("cac:Delivery")
    if doc.get("payment_means"):
        w.open("cac:PaymentMeans")
        w.el("cbc:PaymentMeansCode", doc["payment_means"])
        if doc.get("iban"):
            w.open("cac:PayeeFinancialAccount")
            w.el("cbc:ID", doc["iban"])
            w.close("cac:PayeeFinancialAccount")
        w.close("cac:PaymentMeans")
    if cur != "AED":
        w.open("cac:TaxExchangeRate")
        w.el("cbc:SourceCurrencyCode", cur)
        w.el("cbc:TargetCurrencyCode", "AED")
        w.el("cbc:CalculationRate", num(doc["rate"]))
        w.close("cac:TaxExchangeRate")

    # VAT breakdown, grouped by category and rate, from the line amounts.
    groups = {}
    for ln in doc["lines"]:
        key = (ln["cat"], Decimal(str(ln["pct"])), ln.get("exemption_code", ""), ln.get("exemption_reason", ""))
        g = groups.setdefault(key, [Decimal(0), Decimal(0)])
        g[0] += r2(ln["net"])
        g[1] += r2(ln["vat"])
    total_net = sum(r2(l["net"]) for l in doc["lines"])
    total_vat = sum(g[1] for g in groups.values())
    w.open("cac:TaxTotal")
    w.amount("cbc:TaxAmount", total_vat, cur)
    for (cat, pct, exc, exr), (taxable, tax) in groups.items():
        w.open("cac:TaxSubtotal")
        w.amount("cbc:TaxableAmount", taxable, cur)
        w.amount("cbc:TaxAmount", tax, cur)
        tax_category(w, "cac:TaxCategory", cat, pct, exc, exr)
        w.close("cac:TaxSubtotal")
    w.close("cac:TaxTotal")
    if cur != "AED":
        w.open("cac:TaxTotal")
        w.amount("cbc:TaxAmount", r2(total_vat * Decimal(str(doc["rate"]))), "AED")
        w.close("cac:TaxTotal")
    w.open("cac:LegalMonetaryTotal")
    w.amount("cbc:LineExtensionAmount", total_net, cur)
    w.amount("cbc:TaxExclusiveAmount", total_net, cur)
    w.amount("cbc:TaxInclusiveAmount", total_net + total_vat, cur)
    w.amount("cbc:PayableAmount", total_net + total_vat, cur)
    w.close("cac:LegalMonetaryTotal")

    for ln in doc["lines"]:
        qty = Decimal(str(ln["qty"]))
        price = Decimal(str(ln["price"]))
        gross = r2(qty * price)
        net = r2(ln["net"])
        w.open(line_tag)
        w.el("cbc:ID", ln["id"])
        w.el(qty_tag, num(qty), f' unitCode="{ln["unit"]}"')
        w.amount("cbc:LineExtensionAmount", net, cur)
        if gross != net:
            w.open("cac:AllowanceCharge")
            w.el("cbc:ChargeIndicator", "true" if net > gross else "false")
            if net < gross:
                w.el("cbc:AllowanceChargeReasonCode", "95")
                w.el("cbc:AllowanceChargeReason", "Discount")
            else:
                w.el("cbc:AllowanceChargeReasonCode", "ABK")
                w.el("cbc:AllowanceChargeReason", "Rounding")
            w.amount("cbc:Amount", abs(gross - net), cur)
            w.close("cac:AllowanceCharge")
        w.open("cac:Item")
        w.el("cbc:Description", ln["description"])
        w.el("cbc:Name", ln["name"])
        if ln.get("gtin"):
            w.open("cac:StandardItemIdentification")
            w.el("cbc:ID", ln["gtin"], ' schemeID="0160"')
            w.close("cac:StandardItemIdentification")
        if ln.get("sac"):
            w.open("cac:AdditionalItemIdentification")
            w.el("cbc:ID", ln["sac"], ' schemeID="SAC"')
            w.close("cac:AdditionalItemIdentification")
        if ln.get("item_type") or ln.get("rcm_type"):
            w.open("cac:CommodityClassification")
            if ln.get("rcm_type"):
                w.el("cbc:NatureCode", ln["rcm_type"])
            if ln.get("item_type"):
                w.el("cbc:CommodityCode", ln["item_type"])
            if ln.get("hs_code"):
                w.el("cbc:ItemClassificationCode", ln["hs_code"], ' listID="HS"')
            w.close("cac:CommodityClassification")
        tax_category(w, "cac:ClassifiedTaxCategory", ln["cat"], ln["pct"], ln.get("exemption_code", ""))
        w.close("cac:Item")
        w.open("cac:Price")
        w.el("cbc:PriceAmount", num(price), f' currencyID="{cur}"')
        w.el("cbc:BaseQuantity", "1", f' unitCode="{ln["unit"]}"')
        w.open("cac:AllowanceCharge")
        w.el("cbc:ChargeIndicator", "false")
        w.amount("cbc:Amount", 0, cur)
        w.el("cbc:BaseAmount", num(price), f' currencyID="{cur}"')
        w.close("cac:AllowanceCharge")
        w.close("cac:Price")
        w.open("cac:ItemPriceExtension")
        w.amount("cbc:Amount", net + r2(ln["vat"]), cur)
        if ln["cat"] != "E":
            w.open("cac:TaxTotal")
            w.amount("cbc:TaxAmount", r2(ln["vat"]), cur)
            w.close("cac:TaxTotal")
        w.close("cac:ItemPriceExtension")
        w.close(line_tag)
    w.close(root)
    return '<?xml version="1.0" encoding="UTF-8"?>' + w.text()


SELLER = dict(endpoint="1000000001", street="Sheikh Zayed Road 1", city="Dubai", subdivision="DXB", country="AE",
              trn="100000000100003", name="Cloud IT Test Seller LLC", legal_id="TL-123456", legal_type="TL",
              legal_authority="Dubai Department of Economy and Tourism")
BUYER = dict(endpoint="1000000002", street="Corniche Road 5", city="Abu Dhabi", subdivision="AUH", country="AE",
             trn="100000000200003", name="Test Buyer LLC", legal_id="CN-998877", legal_type="TL",
             legal_authority="Abu Dhabi Department of Economic Development")

SAMPLES = {
    "invoice-standard": dict(
        no="SI-0001", uuid="6f1b8a52-6e2c-4c4f-9e60-1f3a2a7c0001", issue_date="2027-01-15", due_date="2027-02-14",
        type_code="380", transaction_type="00000000", currency="AED", payment_means="30", iban="AE070331234567890123456",
        seller=SELLER, buyer=BUYER,
        lines=[
            dict(id="10000", qty=3, unit="H87", price="333.33", net="900.00", vat="45.00", cat="S", pct=5,
                 name="Laptop stand", description="Aluminium laptop stand", item_type="G", hs_code="940320"),
            dict(id="20000", qty=1, unit="E48", price="1500", net="1500.00", vat="0.00", cat="Z", pct=0,
                 name="Export service", description="Zero-rated service", item_type="S", sac="998313"),
            dict(id="30000", qty=2, unit="H87", price="250", net="500.00", vat="0.00", cat="E", pct=0,
                 name="Residential lease", description="Exempt lease", exemption_code="DL8.46.2",
                 exemption_reason="Supply of residential units"),
        ]),
    "invoice-export-usd": dict(
        no="SI-0002", uuid="6f1b8a52-6e2c-4c4f-9e60-1f3a2a7c0002", issue_date="2027-01-15", due_date="2027-02-14",
        type_code="380", transaction_type="00000001", currency="USD", rate="3.6725", payment_means="30",
        iban="AE070331234567890123456", seller=SELLER,
        buyer=dict(endpoint="9900000099", street="1 Main Street", city="Perth", postcode="6000", subdivision="WA",
                   country="AU", name="Overseas Buyer Pty Ltd"),
        delivery=dict(street="1 Main Street", city="Perth", subdivision="WA", country="AU"),
        lines=[dict(id="10000", qty=10, unit="H87", price="100", net="1000", vat="0", cat="Z", pct=0,
                    name="Widget", description="Exported widget")]),
    "creditnote-standard": dict(
        no="CM-0001", uuid="6f1b8a52-6e2c-4c4f-9e60-1f3a2a7c0003", issue_date="2027-01-20", type_code="381",
        transaction_type="00000000", currency="AED", credit_reason="DL8.61.1.A", billing_ref="SI-0001",
        billing_ref_date="2027-01-15", seller=SELLER, buyer=BUYER,
        lines=[dict(id="10000", qty=1, unit="H87", price="300", net="300", vat="15", cat="S", pct=5,
                    name="Laptop stand", description="Returned laptop stand")]),
    "invoice-reverse-charge": dict(
        no="SI-0003", uuid="6f1b8a52-6e2c-4c4f-9e60-1f3a2a7c0004", issue_date="2027-01-15", due_date="2027-02-14",
        type_code="380", transaction_type="00000000", currency="AED", payment_means="30", iban="AE070331234567890123456",
        seller=SELLER, buyer=BUYER,
        lines=[
            dict(id="10000", qty=5, unit="H87", price="2000", net="10000", vat="0", cat="AE", pct=5,
                 name="Smartphone", description="Smartphones under domestic reverse charge", item_type="G",
                 hs_code="851713", rcm_type="DL8.48.8.2", gtin="04012345678901"),
            dict(id="20000", qty=1, unit="H87", price="100", net="100", vat="5", cat="S", pct=5,
                 name="Phone case", description="Standard rated accessory", item_type="G", hs_code="420232"),
        ]),
    "invoice-ftz-agent-summary": dict(
        no="SI-0004", uuid="6f1b8a52-6e2c-4c4f-9e60-1f3a2a7c0005", issue_date="2027-01-31", due_date="2027-02-28",
        type_code="380", transaction_type="10010100", currency="AED", payment_means="30", iban="AE070331234567890123456",
        period_start="2027-01-01", period_end="2027-01-31", beneficiary_id="100000000300003",
        principal_id="100000000400003", seller=SELLER, buyer=BUYER,
        lines=[dict(id="10000", qty=4, unit="H87", price="250", net="1000", vat="50", cat="S", pct=5,
                    name="Monthly supplies", description="January supplies", item_type="G", hs_code="940320")]),
    "invoice-ecommerce": dict(
        no="SI-0005", uuid="6f1b8a52-6e2c-4c4f-9e60-1f3a2a7c0006", issue_date="2027-01-15", due_date="2027-02-14",
        type_code="380", transaction_type="00000010", currency="AED", payment_means="30", iban="AE070331234567890123456",
        seller=SELLER, buyer=BUYER,
        delivery=dict(street="Corniche Road 5", city="Abu Dhabi", subdivision="AUH", country="AE"),
        lines=[dict(id="10000", qty=1, unit="H87", price="200", net="200", vat="10", cat="S", pct=5,
                    name="Headphones", description="Online order", item_type="G", hs_code="851830")]),
    "invoice-deemed-supply": dict(
        no="SI-0006", uuid="6f1b8a52-6e2c-4c4f-9e60-1f3a2a7c0007", issue_date="2027-01-15",
        type_code="380", transaction_type="01000000", currency="AED",
        seller=SELLER, buyer=BUYER,
        lines=[dict(id="10000", qty=1, unit="H87", price="400", net="400", vat="20", cat="S", pct=5,
                    name="Gift", description="Business gift without consideration", item_type="G", hs_code="940320")]),
    "invoice-margin-scheme": dict(
        no="SI-0007", uuid="6f1b8a52-6e2c-4c4f-9e60-1f3a2a7c0008", issue_date="2027-01-15", due_date="2027-01-15",
        type_code="380", transaction_type="00100000", currency="AED", payment_means="30", iban="AE070331234567890123456",
        seller=SELLER, buyer=BUYER,
        lines=[dict(id="10000", qty=1, unit="H87", price="1000", net="1000", vat="0", cat="N", pct=5,
                    name="Used car", description="Second-hand vehicle under the profit margin scheme", item_type="G",
                    hs_code="870323")]),
    "invoice-commercial-exempt": dict(
        no="SI-0008", uuid="6f1b8a52-6e2c-4c4f-9e60-1f3a2a7c0009", issue_date="2027-01-15", due_date="2027-02-14",
        type_code="480", transaction_type="00000000", currency="AED", payment_means="30", iban="AE070331234567890123456",
        seller=SELLER, buyer=BUYER,
        lines=[
            dict(id="10000", qty=1, unit="E48", price="2000", net="2000", vat="0", cat="E", pct=0,
                 name="Loan arrangement", description="Exempt financial service", item_type="S",
                 exemption_code="DL8.46.1", exemption_reason="Financial services"),
            dict(id="20000", qty=1, unit="E48", price="300", net="300", vat="0", cat="O", pct=0,
                 name="Fine recharge", description="Out of scope recharge", item_type="S"),
        ]),
    "creditnote-commercial-exempt": dict(
        no="CM-0002", uuid="6f1b8a52-6e2c-4c4f-9e60-1f3a2a7c0010", issue_date="2027-01-20", type_code="81",
        transaction_type="00000000", currency="AED", credit_reason="DL8.61.1.C", billing_ref="SI-0008",
        billing_ref_date="2027-01-15", seller=SELLER, buyer=BUYER,
        lines=[dict(id="10000", qty=1, unit="E48", price="500", net="500", vat="0", cat="E", pct=0,
                    name="Loan arrangement", description="Fee reduction", item_type="S",
                    exemption_code="DL8.46.1", exemption_reason="Financial services")]),
}

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    for name, doc in SAMPLES.items():
        with open(f"{out}/{name}.xml", "w", encoding="utf-8") as f:
            f.write(build(doc))
        print("wrote", name)
