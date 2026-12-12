# PINT AE reference checks (UAE)

`pint_ae_reference.py` mirrors the AL codeunit `CIT UAE PINT Builder` element by element.
`check_pint_ae.py` runs the official PINT AE schematron (from `pint-ae-resources-dev.zip`, project files) on its output.

```
pip install saxonche
python3 -I tools/reference/pint_ae_reference.py /tmp/pint-out
python3 -I tools/reference/check_pint_ae.py /path/to/pint-ae-resources-dev /tmp/pint-out/*.xml
```

8 December 2026: all three samples pass both rule sets (PINT UBL and AE jurisdiction rules) with no failed assertions:

| Sample | Covers |
|---|---|
| invoice-standard | AED tax invoice, S + Z + E lines, line discount as allowance, HS code (goods) and SAC (services), credit transfer with IBAN |
| invoice-export-usd | Export (00000001) in USD to a buyer without a Peppol ID (0235:9900000099), delivery address, AED exchange rate, AED VAT total and AED total with VAT |
| creditnote-standard | Tax credit note 381 with reason DL8.61.1.A and preceding invoice reference |

Known gap in the official schematron: `ibr-128-ae` (emirate code list) never fires for seller and buyer addresses, because an
earlier rule in the same pattern matches those addresses first. The AL validator checks the emirate codes itself.

When the AL builder output changes, change `pint_ae_reference.py` the same way and re-run the schematron.
