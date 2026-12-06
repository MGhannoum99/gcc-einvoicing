# GCC E-Invoicing for Business Central

One AL app with a shared e-invoicing core and country modules, built on Microsoft's E-Document framework and AL-Go for GitHub.

- `GCC E-Invoicing/src/Core`: byte and DER helpers, X.509 reader, canonical XML writer, Azure Key Vault client (secp256k1, ES256K)
- `GCC E-Invoicing/src/KSA`: ZATCA Phase 2: UBL 2.1 builder, signer, QR, CSR, Fatoora API client, onboarding, E-Document format and service integration
- `GCC E-Invoicing/src/UAE`: PINT AE module and ASP adapters (from January 2027)
- `GCC E-Invoicing Test`: test app
- `tools/reference`: Python reference checks for the byte-level pieces

## Status

Spike stage (December 2026). Items marked `TODO(spike)` in the code are confirmed against the ZATCA SDK and sandbox before 12 December.

## Placeholders to replace before the first deployment

- Object ID range 70100000..70100599: replace with the AppSource range from Partner Center.
- Affix `CIT`: confirm it is registered in Partner Center.
- `privacyStatement`, `EULA`, `help` URLs in app.json.
