# ZATCA sandbox spike (7 Dec 2026)

Scripts that mirror the AL design byte for byte and run it against the ZATCA developer-portal sandbox
(`https://gw-fatoora.zatca.gov.sa/e-invoicing/developer-portal`, OTP `123345`).

```
python3 tools/spike/make_csr.py /tmp/spike/key.pem      # writes csr.b64 in the current folder
# POST csr.b64 to /compliance with OTP 123345 and save the JSON response as /tmp/spike/csid.json
python3 -I tools/spike/sandbox_spike.py /tmp/spike --sig double --sp sdk
python3 -I tools/spike/sdk_check.py /tmp/spike/results/double-sdk/*.xml
```

Never commit `key.pem` or the CSID responses. Requests need a User-Agent header: Cloudflare in front of the gateway
returns 403 (error 1010) to clients without one.

## Results

| Check | Result |
|---|---|
| Compliance CSID from our hand-built CSR | Issued |
| /compliance/invoices: standard and simplified invoice, credit note, debit note | 6 of 6 PASS (CLEARED / REPORTED), no warnings |
| Invoice hash (our canonical writer vs ZATCA's own C14N) | Identical: the API rejects any mismatch with `invalid-invoice-hash` |
| Production CSID, then /invoices/clearance/single and /invoices/reporting/single | CLEARED and REPORTED |

## What the sandbox does not check

Negative tests showed that the sandbox accepts a wrong SignedProperties digest, a wrong invoice digest inside the
signature, a wrong certificate digest and (for standard invoices) a wrong signature value. Only the invoice hash and,
for simplified invoices, the QR-versus-signature consistency are enforced. So the signature parts were checked against
ZATCA SDK 3.0.8 (`com.zatca.sdk.service.validation.signature.SignatureValidator`, read with `javap`), which is what
`sdk_check.py` re-implements:

1. Signature: `SHA256withECDSA` over the 32 Base64-decoded invoice hash bytes. Our AL signed the hash itself as the
   digest, which the SDK rejects. Fixed: Key Vault now signs SHA-256 of the invoice hash.
2. SignedProperties digest: Base64 of hex SHA-256 of dom4j `asXML()` of the embedded `xades:SignedProperties`, which
   declares `xmlns:xades` on the root and `xmlns:ds` on each ds element, and self-closes the empty `ds:DigestMethod`.
   Our compact form differed only by `></ds:DigestMethod>`. Fixed in `BuildSignedProperties`. The indented
   wes4m/zatca-xml-js template also passes this check, so both are valid; we keep the compact one.
3. Issuer name: Java `getIssuerDN().getName()` form, for example `CN=PRZEINVOICESCA4-CA, DC=extgazt, DC=gov, DC=local`,
   which `CIT X509 Reader.IssuerName` already produces.
