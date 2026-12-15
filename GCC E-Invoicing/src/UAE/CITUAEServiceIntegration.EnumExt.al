namespace CloudIT.EInvoicing.UAE;

using Microsoft.eServices.EDocument.Integration;
using Microsoft.eServices.EDocument.Integration.Interfaces;

enumextension 70827776 "CIT UAE Service Integration" extends "Service Integration"
{
    value(70827775; "CIT UAE ASP")
    {
        Caption = 'UAE Accredited Service Provider';
        Implementation = IDocumentSender = "CIT UAE Integration", IDocumentReceiver = "CIT UAE Integration";
    }
}
