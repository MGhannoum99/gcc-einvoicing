namespace CloudIT.EInvoicing.KSA;

using System.Text;

/// <summary>
/// Fatoora API calls (Developer Portal manual, API summary): compliance CSID, compliance
/// check, production CSID, renewal, clearance and reporting. Basic authentication uses
/// binarySecurityToken:secret; the secret stays SecretText end to end.
/// </summary>
codeunit 70100012 "CIT ZATCA API Client"
{
    Access = Public;

    var
        LastStatusCode: Integer;
        LastResponseText: Text;
        LastRequest: HttpRequestMessage;
        LastResponse: HttpResponseMessage;
        AcceptVersionTxt: Label 'V2', Locked = true;
        UserAgentTxt: Label 'CloudIT-GCC-EInvoicing/1.0', Locked = true;
        RateLimitedErr: Label 'ZATCA is busy or limiting requests from this Business Central environment (%1, HTTP %2). Wait a few minutes, then try again.', Comment = '%1 = API path, %2 = status code';
        ApiErr: Label 'ZATCA returned HTTP %1 for %2: %3', Comment = '%1 = status code, %2 = API name, %3 = response';

    procedure RequestComplianceCsid(Setup: Record "CIT ZATCA Setup"; Otp: Text; CsrForApi: Text; var RequestId: Text; var BinarySecurityToken: Text; var Secret: SecretText)
    var
        Body: JsonObject;
        Response: JsonObject;
    begin
        Body.Add('csr', CsrForApi);
        Response := Send(Setup, 'POST', '/compliance', Body, Otp, '', false, '', true);
        ReadCsidResponse(Response, RequestId, BinarySecurityToken, Secret);
    end;

    procedure ComplianceCheck(Setup: Record "CIT ZATCA Setup"; BinarySecurityToken: Text; Secret: SecretText; InvoiceHash: Text; Uuid: Text; InvoiceXmlBase64: Text): JsonObject
    begin
        exit(Send(Setup, 'POST', '/compliance/invoices', InvoiceBody(InvoiceHash, Uuid, InvoiceXmlBase64), '', BinarySecurityToken, false, '', false, Secret));
    end;

    procedure RequestProductionCsid(Setup: Record "CIT ZATCA Setup"; ComplianceToken: Text; ComplianceSecret: SecretText; ComplianceRequestId: Text; var RequestId: Text; var BinarySecurityToken: Text; var Secret: SecretText)
    var
        Body: JsonObject;
        Response: JsonObject;
    begin
        Body.Add('compliance_request_id', ComplianceRequestId);
        Response := Send(Setup, 'POST', '/production/csids', Body, '', ComplianceToken, false, '', true, ComplianceSecret);
        ReadCsidResponse(Response, RequestId, BinarySecurityToken, Secret);
    end;

    procedure RenewProductionCsid(Setup: Record "CIT ZATCA Setup"; Otp: Text; CsrForApi: Text; ProductionToken: Text; ProductionSecret: SecretText; var RequestId: Text; var BinarySecurityToken: Text; var Secret: SecretText)
    var
        Body: JsonObject;
        Response: JsonObject;
    begin
        Body.Add('csr', CsrForApi);
        Response := Send(Setup, 'PATCH', '/production/csids', Body, Otp, ProductionToken, false, '', true, ProductionSecret);
        ReadCsidResponse(Response, RequestId, BinarySecurityToken, Secret);
    end;

    /// <summary>B2B clearance. Returns the response; "clearedInvoice" holds the cleared XML (Base64) that becomes the legal invoice.</summary>
    procedure ClearInvoice(Setup: Record "CIT ZATCA Setup"; ProductionToken: Text; ProductionSecret: SecretText; InvoiceHash: Text; Uuid: Text; InvoiceXmlBase64: Text): JsonObject
    begin
        exit(Send(Setup, 'POST', '/invoices/clearance/single', InvoiceBody(InvoiceHash, Uuid, InvoiceXmlBase64), '', ProductionToken, true, '1', false, ProductionSecret));
    end;

    /// <summary>B2C reporting, within 24 hours of issue.</summary>
    procedure ReportInvoice(Setup: Record "CIT ZATCA Setup"; ProductionToken: Text; ProductionSecret: SecretText; InvoiceHash: Text; Uuid: Text; InvoiceXmlBase64: Text): JsonObject
    begin
        exit(Send(Setup, 'POST', '/invoices/reporting/single', InvoiceBody(InvoiceHash, Uuid, InvoiceXmlBase64), '', ProductionToken, true, '0', false, ProductionSecret));
    end;

    procedure GetLastStatusCode(): Integer
    begin
        exit(LastStatusCode);
    end;

    procedure GetLastResponseText(): Text
    begin
        exit(LastResponseText);
    end;

    /// <summary>The last request and response, for the E-Document integration log.</summary>
    procedure GetLastHttpMessages(var Request: HttpRequestMessage; var Response: HttpResponseMessage)
    begin
        Request := LastRequest;
        Response := LastResponse;
    end;

    local procedure InvoiceBody(InvoiceHash: Text; Uuid: Text; InvoiceXmlBase64: Text): JsonObject
    var
        Body: JsonObject;
    begin
        Body.Add('invoiceHash', InvoiceHash);
        Body.Add('uuid', Uuid);
        Body.Add('invoice', InvoiceXmlBase64);
        exit(Body);
    end;

    local procedure ReadCsidResponse(Response: JsonObject; var RequestId: Text; var BinarySecurityToken: Text; var Secret: SecretText)
    var
        Token: JsonToken;
    begin
        Response.Get('requestID', Token);
        RequestId := Token.AsValue().AsText();
        Response.Get('binarySecurityToken', Token);
        BinarySecurityToken := Token.AsValue().AsText();
        Response.Get('secret', Token);
        Secret := Token.AsValue().AsText();
    end;

    local procedure Send(Setup: Record "CIT ZATCA Setup"; Method: Text; Path: Text; Body: JsonObject; Otp: Text; BinarySecurityToken: Text; SetClearanceStatus: Boolean; ClearanceStatus: Text; FailOnError: Boolean): JsonObject
    var
        NoSecret: SecretText;
    begin
        exit(Send(Setup, Method, Path, Body, Otp, BinarySecurityToken, SetClearanceStatus, ClearanceStatus, FailOnError, NoSecret));
    end;

    local procedure Send(Setup: Record "CIT ZATCA Setup"; Method: Text; Path: Text; Body: JsonObject; Otp: Text; BinarySecurityToken: Text; SetClearanceStatus: Boolean; ClearanceStatus: Text; FailOnError: Boolean; Secret: SecretText): JsonObject
    var
        Response: HttpResponseMessage;
        BodyText: Text;
        Result: JsonObject;
        Attempt: Integer;
    begin
        Body.WriteTo(BodyText);
        // Cloudflare in front of the gateway rate-limits per caller IP (HTTP 429, error 1015), and
        // Business Central online shares its outbound IPs. The limit clears within about two minutes.
        // 502-504 mean the gateway did not answer Cloudflare in time; these also pass on retry.
        for Attempt := 1 to MaxAttempts() do begin
            SendOnce(Setup, Method, Path, BodyText, Otp, BinarySecurityToken, SetClearanceStatus, ClearanceStatus, Secret, LastRequest, Response);
            LastResponse := Response;
            LastStatusCode := Response.HttpStatusCode();
            Response.Content().ReadAs(LastResponseText);
            if (not IsTransient(LastStatusCode)) or (Attempt = MaxAttempts()) then
                break;
            Sleep(RetryDelayMs(Attempt));
        end;
        if FailOnError and not Response.IsSuccessStatusCode() then
            if IsTransient(LastStatusCode) then
                Error(RateLimitedErr, Path, LastStatusCode)
            else
                Error(ApiErr, LastStatusCode, Path, LastResponseText);
        if LastResponseText <> '' then
            if Result.ReadFrom(LastResponseText) then;
        exit(Result);
    end;

    local procedure SendOnce(Setup: Record "CIT ZATCA Setup"; Method: Text; Path: Text; BodyText: Text; Otp: Text; BinarySecurityToken: Text; SetClearanceStatus: Boolean; ClearanceStatus: Text; Secret: SecretText; var Request: HttpRequestMessage; var Response: HttpResponseMessage)
    var
        Client: HttpClient;
        Content: HttpContent;
        ContentHeaders: HttpHeaders;
        Headers: HttpHeaders;
    begin
        Clear(Request);
        Content.WriteFrom(BodyText);
        Content.GetHeaders(ContentHeaders);
        ContentHeaders.Remove('Content-Type');
        ContentHeaders.Add('Content-Type', 'application/json');
        Request.Method(Method);
        Request.SetRequestUri(Setup.GetBaseUrl() + Path);
        Request.Content(Content);
        Request.GetHeaders(Headers);
        Headers.Add('Accept', 'application/json');
        Headers.Add('Accept-Language', 'en');
        Headers.Add('Accept-Version', AcceptVersionTxt);
        // Cloudflare in front of the Fatoora gateway answers 403 (error 1010) to requests without a User-Agent.
        Headers.Add('User-Agent', UserAgentTxt);
        if Otp <> '' then
            Headers.Add('OTP', Otp);
        if SetClearanceStatus then
            Headers.Add('Clearance-Status', ClearanceStatus);
        if BinarySecurityToken <> '' then
            Headers.Add('Authorization', BasicAuth(BinarySecurityToken, Secret));
        Client.Send(Request, Response);
    end;

    local procedure MaxAttempts(): Integer
    begin
        exit(3);
    end;

    /// <summary>Rate limit or gateway outage: worth retrying, and the caller should stop sending more documents.</summary>
    procedure IsTransient(StatusCode: Integer): Boolean
    begin
        exit(StatusCode in [0, 429, 502, 503, 504]);
    end;

    /// <summary>30 then 45 seconds between attempts.</summary>
    local procedure RetryDelayMs(Attempt: Integer): Integer
    begin
        exit((15 + Attempt * 15) * 1000);
    end;

    local procedure BasicAuth(BinarySecurityToken: Text; Secret: SecretText): SecretText
    var
        Base64Convert: Codeunit "Base64 Convert";
    begin
        // Base64 Convert.ToBase64(SecretText) was added to the System Application in BCApps #1857
        // (Aug 2024, shipped in 25.0), so it is available in our minimum version 27.0.
        exit(SecretStrSubstNo('Basic %1', Base64Convert.ToBase64(SecretStrSubstNo('%1:%2', BinarySecurityToken, Secret))));
    end;
}
