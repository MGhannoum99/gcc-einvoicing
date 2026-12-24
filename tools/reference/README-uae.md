# PINT AE reference checks (UAE)

`pint_ae_reference.py` mirrors the AL codeunit `CIS UAE PINT Builder` element by element.
`check_pint_ae.py` runs the official PINT AE schematron (PINT AE 1.0.5 `resources.zip` from docs.peppol.eu/poac/ae/v1.0.5/pint-ae/, saved in project files as `pint-ae-resources-1.0.5.zip`) on its output.

```
pip install saxonche
python3 -I tools/reference/pint_ae_reference.py /tmp/pint-out
python3 -I tools/reference/check_pint_ae.py /path/to/unzipped-resources /tmp/pint-out/*.xml
```

24 December 2026: all ten samples pass both PINT AE 1.0.5 rule sets (mandatory since 3 December 2026) (PINT UBL and AE jurisdiction rules) with no failed assertions:

| Sample | Covers |
|---|---|
| invoice-standard | AED tax invoice, S + Z + E lines, line discount as allowance, HS code (goods) and SAC (services), credit transfer with IBAN |
| invoice-export-usd | Export (00000001) in USD to a buyer without a Peppol ID (0235:9900000099), delivery address, AED exchange rate, AED VAT total and AED total with VAT |
| creditnote-standard | Tax credit note 381 with reason DL8.61.1.A and preceding invoice reference |
| invoice-reverse-charge | Domestic reverse charge (AE) line with goods type DL8.48.8.2 (BTAE-09) and GTIN, next to a standard rated line |
| invoice-ftz-agent-summary | Flags 10010100: free trade zone beneficiary (BTAE-01), summary invoice period (IBG-14), disclosed agent principal (BTAE-14) |
| invoice-ecommerce | Flag 00000010: e-commerce supply with deliver-to address |
| invoice-deemed-supply | Flag 01000000: deemed supply without due date or payment means |
| invoice-margin-scheme | Flag 00100000: profit margin scheme, category N at 5% with zero VAT, taxable amount = full price |
| invoice-commercial-exempt | Commercial invoice 480 (guidelines v2.1 18.3.1): only exempt (E) and out-of-scope (O) lines, buyer legal ID |
| creditnote-commercial-exempt | Commercial credit note 81 with reason DL8.61.1.C |

Negative checks run on 24 December: a margin invoice with an S line fails ibr-116-ae, N at 0% fails ibr-111-ae/ibr-102-ae,
the commercial sample sent as 380 fails ibr-151-ae, and a buyer at 0235:9900000098 with no TRN fails ibr-135-ae. In 1.0.5,
`ibr-128-ae` (emirate codes) now fires for party addresses; in 1.0.4 it did not.

When the AL builder output changes, change `pint_ae_reference.py` the same way and re-run the schematron.
