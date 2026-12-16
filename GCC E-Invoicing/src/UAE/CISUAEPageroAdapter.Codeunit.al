namespace CloudIT.EInvoicing.UAE;

using System.Text;
using System.Utilities;

/// <summary>
/// Pagero (Pagero Gulf is a UAE Accredited Service Provider). Built from Pagero's public partner
/// documentation: File API v2 to send (POST /files, multipart) and to follow processing
/// (GET /fileparts?fileId=), OAuth 2.0 authorization code grant on sso.pageroonline.com with a
/// rolling refresh token. Receiving supplier documents goes through Pagero's Document API, which is
/// not wired yet: ListIncomingDocuments returns nothing until it is tested in a Pagero test account.
/// </summary>
codeunit 70827782 "CIS UAE Pagero Adapter" implements "CIS UAE ASP Adapter"
{
    Access = Internal;

    var
        FileApiUrlTxt: Label 'https://api.pageroonline.com/file/v2', Locked = true;
        DocumentApiUrlTxt: Label 'https://api.pageroonline.com/document/v1', Locked = true;
        AuthorizeUrlTxt: Label 'https://sso.pageroonline.com/oauth/v2/oauth-authorize', Locked = true;
        TokenUrlTxt: Label 'https://sso.pageroonline.com/oauth/v2/oauth-token', Locked = true;
        RedirectUrlTxt: Label 'https://businesscentral.dynamics.com/OAuthLanding.htm', Locked = true;
        RefreshTokenKeyTxt: Label 'CIS-UAE-Pagero-RefreshToken', Locked = true;
        AccessTokenKeyTxt: Label 'CIS-UAE-Pagero-AccessToken', Locked = true;
        AccessTokenExpiryKeyTxt: Label 'CIS-UAE-Pagero-AccessTokenExpiry', Locked = true;
        BoundaryTxt: Label 'cit-uae-pagero-boundary-7d1f3c', Locked = true;
        UserAgentTxt: Label 'CloudIT-GCC-EInvoicing/1.0', Locked = true;
        MissingSetupErr: Label 'Enter the Pagero client ID and client secret (API secret) in UAE E-Invoicing Setup first.';
        NotConnectedErr: Label 'Business Central is not connected to Pagero. Use Connect to ASP in UAE E-Invoicing Setup.';
        NoCodeErr: Label 'No authorization code was entered.';
        TokenErr: Label 'Pagero did not issue a token (HTTP %1): %2', Comment = '%1 = status code, %2 = response';
        ConnectedMsg: Label 'Connected to Pagero.';
        SendErr: Label 'Pagero did not accept the file (HTTP %1): %2', Comment = '%1 = status code, %2 = response';
        ProcessingTxt: Label 'Pagero is processing the document (%1).', Comment = '%1 = processing status';
        AcceptedTxt: Label 'Pagero processed the file. The FTA reporting status follows from Pagero.';
        WaitingTxt: Label 'Pagero needs an action on this document in Pagero Online: %1', Comment = '%1 = possible actions';
        StatusErr: Label 'Pagero status request failed (HTTP %1): %2', Comment = '%1 = status code, %2 = response';
        NoInboundErr: Label 'Receiving documents from Pagero is not available yet in this version.';

    procedure SetDefaults(var Setup: Record "CIS UAE Setup")
    begin
        if Setup."ASP API URL" = '' then
            Setup."ASP API URL" := FileApiUrlTxt;
        if Setup."ASP Inbound API URL" = '' then
            Setup."ASP Inbound API URL" := DocumentApiUrlTxt;
        if Setup."ASP Authorize URL" = '' then
            Setup."ASP Authorize URL" := AuthorizeUrlTxt;
        if Setup."ASP Token URL" = '' then
            Setup."ASP Token URL" := TokenUrlTxt;
        if Setup."ASP Redirect URL" = '' then
            Setup."ASP Redirect URL" := RedirectUrlTxt;
    end;

    /// <summary>Opens the Pagero sign-in, asks for the code from the redirect address and exchanges it for tokens.</summary>
    procedure Connect(var Setup: Record "CIS UAE Setup")
    var
        AuthCodePage: Page "CIS UAE ASP Auth Code";
        Uri: Codeunit Uri;
        AuthCode: Text;
        State: Text;
    begin
        if (Setup."ASP Client ID" = '') or not Setup.HasApiSecret() then
            Error(MissingSetupErr);
        SetDefaults(Setup);
        Setup.Modify();
        State := DelChr(Format(CreateGuid()), '=', '{}-');
        Hyperlink(Setup."ASP Authorize URL" + '?response_type=code&client_id=' + Uri.EscapeDataString(Setup."ASP Client ID") +
            '&redirect_uri=' + Uri.EscapeDataString(Setup."ASP Redirect URL") + '&scope=all&state=' + State);
        if AuthCodePage.RunModal() <> Action::OK then
            exit;
        AuthCode := Uri.UnescapeDataString(AuthCodePage.GetAuthCode());
        if AuthCode = '' then
            Error(NoCodeErr);
        RequestTokens(Setup, SecretStrSubstNo('grant_type=authorization_code&code=%1&redirect_uri=%2', Uri.EscapeDataString(AuthCode), Uri.EscapeDataString(Setup."ASP Redirect URL")));
        Message(ConnectedMsg);
    end;

    procedure SendDocument(Setup: Record "CIS UAE Setup"; var Submission: Record "CIS UAE Submission"; DocumentXml: Codeunit "Temp Blob"; var HttpRequest: HttpRequestMessage; var HttpResponse: HttpResponseMessage): Text
    var
        Client: HttpClient;
        Content: HttpContent;
        ContentHeaders: HttpHeaders;
        Headers: HttpHeaders;
        Body: Codeunit "Temp Blob";
        Result: JsonObject;
        Token: JsonToken;
        ResponseText: Text;
        BodyInStr: InStream;
    begin
        BuildMultipart(Setup, Submission, DocumentXml, Body);
        Body.CreateInStream(BodyInStr);
        Content.WriteFrom(BodyInStr);
        Content.GetHeaders(ContentHeaders);
        ContentHeaders.Remove('Content-Type');
        ContentHeaders.Add('Content-Type', 'multipart/form-data; boundary=' + BoundaryTxt);

        HttpRequest.Method('POST');
        HttpRequest.SetRequestUri(ApiUrl(Setup) + '/files');
        HttpRequest.Content(Content);
        HttpRequest.GetHeaders(Headers);
        AddCommonHeaders(Setup, Headers);
        Client.Send(HttpRequest, HttpResponse);

        HttpResponse.Content().ReadAs(ResponseText);
        Submission."HTTP Status" := HttpResponse.HttpStatusCode();
        Submission.SetLastResponse(ResponseText);
        if not HttpResponse.IsSuccessStatusCode() then begin
            Submission.Status := Submission.Status::Error;
            Submission."Status Message" := CopyStr(StrSubstNo(SendErr, HttpResponse.HttpStatusCode(), ResponseText), 1, MaxStrLen(Submission."Status Message"));
            exit('');
        end;
        Submission.Status := Submission.Status::Sent;
        Submission."Status Message" := '';
        if Result.ReadFrom(ResponseText) then
            if Result.Get('id', Token) then
                exit(Token.AsValue().AsText());
        exit('');
    end;

    procedure GetStatus(Setup: Record "CIS UAE Setup"; var Submission: Record "CIS UAE Submission"; var HttpRequest: HttpRequestMessage; var HttpResponse: HttpResponseMessage): Boolean
    var
        Client: HttpClient;
        Headers: HttpHeaders;
        Uri: Codeunit Uri;
        Result: JsonObject;
        Items: JsonToken;
        Filepart: JsonToken;
        ResponseText: Text;
        PartStatus: Text;
    begin
        HttpRequest.Method('GET');
        HttpRequest.SetRequestUri(ApiUrl(Setup) + '/fileparts?fileId=' + Uri.EscapeDataString(Submission."ASP Document ID"));
        HttpRequest.GetHeaders(Headers);
        AddCommonHeaders(Setup, Headers);
        Client.Send(HttpRequest, HttpResponse);

        HttpResponse.Content().ReadAs(ResponseText);
        Submission."HTTP Status" := HttpResponse.HttpStatusCode();
        Submission.SetLastResponse(ResponseText);
        if not HttpResponse.IsSuccessStatusCode() then begin
            // Keep polling: a failed status request says nothing about the document.
            Submission."Status Message" := CopyStr(StrSubstNo(StatusErr, HttpResponse.HttpStatusCode(), ResponseText), 1, MaxStrLen(Submission."Status Message"));
            exit(false);
        end;

        // Fileparts track a file while Pagero processes it and when it fails. A file with no
        // filepart in Processing, AwaitingInteraction or Error was processed.
        if Result.ReadFrom(ResponseText) then
            if Result.Get('items', Items) then
                if Items.IsArray() then
                    foreach Filepart in Items.AsArray() do begin
                        PartStatus := GetText(Filepart, 'status');
                        case PartStatus of
                            'Error', 'Cancelled':
                                begin
                                    Submission.Status := Submission.Status::Rejected;
                                    Submission."Status Message" := CopyStr(DescribeError(Filepart), 1, MaxStrLen(Submission."Status Message"));
                                    exit(true);
                                end;
                            'AwaitingInteraction':
                                begin
                                    Submission.Status := Submission.Status::Error;
                                    Submission."Status Message" := CopyStr(StrSubstNo(WaitingTxt, GetRaw(Filepart, 'possibleActions')), 1, MaxStrLen(Submission."Status Message"));
                                    exit(true);
                                end;
                            'Processing':
                                begin
                                    Submission."Status Message" := CopyStr(StrSubstNo(ProcessingTxt, GetText(Filepart, 'processingStatus')), 1, MaxStrLen(Submission."Status Message"));
                                    exit(false);
                                end;
                        end;
                    end;
        Submission.Status := Submission.Status::"Accepted by ASP";
        Submission."Status Message" := AcceptedTxt;
        exit(true);
    end;

    procedure ListIncomingDocuments(Setup: Record "CIS UAE Setup"; var DocumentIds: List of [Text]; var HttpRequest: HttpRequestMessage; var HttpResponse: HttpResponseMessage)
    begin
        // Document API (GET /documents, POST /documents/fetch) is wired after testing in a Pagero test account.
    end;

    procedure DownloadIncomingDocument(Setup: Record "CIS UAE Setup"; DocumentId: Text; var DocumentXml: Codeunit "Temp Blob"; var HttpRequest: HttpRequestMessage; var HttpResponse: HttpResponseMessage)
    begin
        Error(NoInboundErr);
    end;

    procedure MarkIncomingDocumentReceived(Setup: Record "CIS UAE Setup"; DocumentId: Text)
    begin
    end;

    local procedure BuildMultipart(Setup: Record "CIS UAE Setup"; Submission: Record "CIS UAE Submission"; DocumentXml: Codeunit "Temp Blob"; var Body: Codeunit "Temp Blob")
    var
        OutStr: OutStream;
        XmlInStr: InStream;
        CrLf: Text[2];
    begin
        CrLf[1] := 13;
        CrLf[2] := 10;
        Body.CreateOutStream(OutStr, TextEncoding::UTF8);
        WritePart(OutStr, CrLf, 'sendMode', SendMode(Setup));
        WritePart(OutStr, CrLf, 'documentType', 'Invoice');
        WritePart(OutStr, CrLf, 'senderReference', SenderReference(Submission));
        if Setup."ASP Company ID" <> '' then
            WritePart(OutStr, CrLf, 'sendingCompanyId', Setup."ASP Company ID");
        OutStr.WriteText('--' + BoundaryTxt + CrLf);
        OutStr.WriteText('Content-Disposition: form-data; name="payload"; filename="' + SenderReference(Submission) + '.xml"' + CrLf);
        OutStr.WriteText('Content-Type: application/xml' + CrLf + CrLf);
        DocumentXml.CreateInStream(XmlInStr, TextEncoding::UTF8);
        CopyStream(OutStr, XmlInStr);
        OutStr.WriteText(CrLf + '--' + BoundaryTxt + '--' + CrLf);
    end;

    local procedure WritePart(var OutStr: OutStream; CrLf: Text[2]; Name: Text; Value: Text)
    begin
        OutStr.WriteText('--' + BoundaryTxt + CrLf);
        OutStr.WriteText('Content-Disposition: form-data; name="' + Name + '"' + CrLf + CrLf);
        OutStr.WriteText(Value + CrLf);
    end;

    local procedure SendMode(Setup: Record "CIS UAE Setup"): Text
    begin
        if Setup."ASP Environment" = Setup."ASP Environment"::Production then
            exit('Production');
        exit('Test');
    end;

    /// <summary>Unique per send, so a resend is never taken for a duplicate.</summary>
    local procedure SenderReference(Submission: Record "CIS UAE Submission"): Text
    begin
        exit(DelChr(Submission."Document No.", '=', ' /\') + '-' + Format(Submission."E-Document Entry No.") + '-' + Format(CurrentDateTime(), 0, '<Year4><Month,2><Day,2><Hours24,2><Minutes,2><Seconds,2>'));
    end;

    local procedure AddCommonHeaders(Setup: Record "CIS UAE Setup"; var Headers: HttpHeaders)
    begin
        Headers.Add('Accept', 'application/json');
        Headers.Add('User-Agent', UserAgentTxt);
        Headers.Add('Authorization', SecretStrSubstNo('Bearer %1', GetAccessToken(Setup)));
    end;

    [NonDebuggable]
    local procedure GetAccessToken(Setup: Record "CIS UAE Setup") AccessToken: SecretText
    var
        RefreshToken: SecretText;
        ExpiryText: Text;
        Expiry: DateTime;
    begin
        if IsolatedStorage.Get(AccessTokenKeyTxt, DataScope::Company, AccessToken) and IsolatedStorage.Get(AccessTokenExpiryKeyTxt, DataScope::Company, ExpiryText) then
            if Evaluate(Expiry, ExpiryText, 9) then
                if Expiry > CurrentDateTime() + 60000 then
                    exit(AccessToken);
        if not IsolatedStorage.Get(RefreshTokenKeyTxt, DataScope::Company, RefreshToken) then
            Error(NotConnectedErr);
        // Pagero issues URL-safe tokens, so the refresh token goes into the form body as it is.
        RequestTokens(Setup, SecretStrSubstNo('grant_type=refresh_token&refresh_token=%1', RefreshToken));
        IsolatedStorage.Get(AccessTokenKeyTxt, DataScope::Company, AccessToken);
    end;

    local procedure ApiUrl(Setup: Record "CIS UAE Setup"): Text
    var
        Url: Text;
    begin
        Url := Setup."ASP API URL";
        exit(Url.TrimEnd('/'));
    end;

    /// <summary>Calls the token endpoint with client credentials as Basic auth and stores the tokens.</summary>
    [NonDebuggable]
    local procedure RequestTokens(Setup: Record "CIS UAE Setup"; Body: SecretText)
    var
        Base64Convert: Codeunit "Base64 Convert";
        Client: HttpClient;
        Request: HttpRequestMessage;
        Response: HttpResponseMessage;
        Content: HttpContent;
        ContentHeaders: HttpHeaders;
        Headers: HttpHeaders;
        Result: JsonObject;
        Token: JsonToken;
        ResponseText: Text;
        ExpiresIn: Integer;
    begin
        Content.WriteFrom(Body);
        Content.GetHeaders(ContentHeaders);
        ContentHeaders.Remove('Content-Type');
        ContentHeaders.Add('Content-Type', 'application/x-www-form-urlencoded');
        Request.Method('POST');
        Request.SetRequestUri(Setup."ASP Token URL");
        Request.Content(Content);
        Request.GetHeaders(Headers);
        Headers.Add('Accept', 'application/json');
        Headers.Add('User-Agent', UserAgentTxt);
        Headers.Add('Authorization', SecretStrSubstNo('Basic %1', Base64Convert.ToBase64(SecretStrSubstNo('%1:%2', Setup."ASP Client ID", Setup.GetApiSecret()))));
        Client.Send(Request, Response);
        Response.Content().ReadAs(ResponseText);
        if not Response.IsSuccessStatusCode() then
            Error(TokenErr, Response.HttpStatusCode(), ResponseText);
        if not Result.ReadFrom(ResponseText) then
            Error(TokenErr, Response.HttpStatusCode(), ResponseText);
        if not Result.Get('access_token', Token) then
            Error(TokenErr, Response.HttpStatusCode(), '');
        IsolatedStorage.Set(AccessTokenKeyTxt, Token.AsValue().AsText(), DataScope::Company);
        // Pagero's refresh token has a rolling lifetime: store the new one each time.
        if Result.Get('refresh_token', Token) then
            IsolatedStorage.Set(RefreshTokenKeyTxt, Token.AsValue().AsText(), DataScope::Company);
        ExpiresIn := 600;
        if Result.Get('expires_in', Token) then
            ExpiresIn := Token.AsValue().AsInteger();
        IsolatedStorage.Set(AccessTokenExpiryKeyTxt, Format(CurrentDateTime() + ExpiresIn * 1000, 0, 9), DataScope::Company);
    end;

    local procedure DescribeError(Filepart: JsonToken): Text
    var
        ErrorToken: JsonToken;
        DocumentErrors: JsonToken;
        DocumentError: JsonToken;
        Description: Text;
    begin
        if not Filepart.AsObject().Get('error', ErrorToken) then
            exit(GetText(Filepart, 'status'));
        Description := GetText(ErrorToken, 'description');
        if ErrorToken.AsObject().Get('documentErrors', DocumentErrors) then
            if DocumentErrors.IsArray() then
                foreach DocumentError in DocumentErrors.AsArray() do
                    Description += ' | ' + GetText(DocumentError, 'title') + ': ' + GetText(DocumentError, 'description');
        exit(Description);
    end;

    local procedure GetText(Object: JsonToken; Name: Text): Text
    var
        Token: JsonToken;
    begin
        if not Object.IsObject() then
            exit('');
        if not Object.AsObject().Get(Name, Token) then
            exit('');
        if not Token.IsValue() then
            exit('');
        if Token.AsValue().IsNull() then
            exit('');
        exit(Token.AsValue().AsText());
    end;

    local procedure GetRaw(Object: JsonToken; Name: Text): Text
    var
        Token: JsonToken;
        Raw: Text;
    begin
        if not Object.IsObject() then
            exit('');
        if not Object.AsObject().Get(Name, Token) then
            exit('');
        Token.WriteTo(Raw);
        exit(Raw);
    end;
}
