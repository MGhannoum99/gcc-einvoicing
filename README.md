# GCC E-Invoicing for Business Central

One AL app with a shared e-invoicing core and country modules, built on Microsoft's E-Document framework and AL-Go for GitHub.

- `GCC E-Invoicing/src/Core`: byte and DER helpers, X.509 reader, canonical XML writer, Azure Key Vault client (secp256k1, ES256K)
- `GCC E-Invoicing/src/KSA`: ZATCA Phase 2: UBL 2.1 builder, signer, QR, CSR, Fatoora API client, onboarding, E-Document format and service integration
- `GCC E-Invoicing/src/UAE`: PINT AE module: mapping, pre-send validation, PINT AE builder, E-Document format and ASP service integration with one adapter per ASP (a loopback test adapter until the first ASP is chosen). Incoming supplier e-invoices go through Microsoft's UBL reader into draft purchase invoices
- `GCC E-Invoicing Test`: test app
- `tools/reference`: Python reference checks for the byte-level pieces, and the PINT AE reference builder checked against the official schematron (`README-uae.md`)
- `tools/spike`: sandbox spike scripts (CSR, signing per the AL design, SDK signature check)

## Status

Spike done 7 December 2026: compliance CSID, the six compliance documents, production CSID, clearance and reporting all pass in the ZATCA developer-portal sandbox, and the signature parts match ZATCA SDK 3.0.8's SignatureValidator. See `tools/spike/README.md`.

## Placeholders to replace before the first deployment

- Object ID range: Cloud IT's PSBC range 70827575..70828574 (account 6667888). Main app 70827575..70828074 (KSA and core from 70827575, UAE from 70827775), test app 70828075..70828174, the rest reserved.
- Affix `CIS`: registered to publisher "Cloud IT Service" since April 2021 (confirmed by d365val, 16 Dec 2026). Longer prefixes such as `CIS ZATCA` need no separate registration.
- `privacyStatement`, `EULA`, `help` URLs in app.json.
