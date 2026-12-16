namespace CloudIT.EInvoicing.UAE;

using Microsoft.eServices.EDocument.Integration;
using Microsoft.eServices.EDocument.Integration.Interfaces;

enumextension 70827776 "CIS UAE Service Integration" extends "Service Integration"
{
    value(70827775; "CIS UAE ASP")
    {
        Caption = 'UAE Accredited Service Provider';
        Implementation = IDocumentSender = "CIS UAE Integration", IDocumentReceiver = "CIS UAE Integration";
    }
}
