namespace CloudIT.EInvoicing.Core;

/// <summary>
/// Azure Key Vault client for secp256k1 keys (curve P-256K, algorithm ES256K).
/// The private key never leaves the vault: we create the key there, read its public
/// coordinates, and ask the vault to sign 32-byte SHA-256 digests.
/// Authentication: Microsoft Entra client credentials; the client secret is kept in
/// Isolated Storage and handled as SecretText.
/// </summary>
codeunit 70100004 "CIT Key Vault Client"
{
    Access = Public;

    var
        Bytes: Codeunit "CIT Bytes";
        Der: Codeunit "CIT DER";
        TenantId: Text;
        ClientId: Text;
        VaultUrl: Text;
        ClientSecret: SecretText;
        AccessToken: SecretText;
        TokenExpiresAt: DateTime;
        Initialized: Boolean;
        ApiVersionTxt: Label 'api-version=7.4', Locked = true;
        TokenUrlTxt: Label 'https://login.microsoftonline.com/%1/oauth2/v2.0/token', Locked = true;
        ScopeTxt: Label 'https://vault.azure.net/.default', Locked = true;
        NotInitializedErr: Label 'The Key Vault connection is not set up. Open ZATCA Setup and complete the Key Vault fields.';
        KeyVaultErr: Label 'Azure Key Vault returned an error (HTTP %1): %2', Comment = '%1 = status code, %2 = response body';
        TokenErr: Label 'Could not sign in to Microsoft Entra for Key Vault (HTTP %1).', Comment = '%1 = status code';

    procedure Initialize(NewTenantId: Text; NewClientId: Text; NewClientSecret: SecretText; NewVaultUrl: Text)
    begin
        TenantId := NewTenantId;
        ClientId := NewClientId;
        ClientSecret := NewClientSecret;
        VaultUrl := NewVaultUrl.TrimEnd('/');
        Initialized := true;
    end;

    /// <summary>Creates an EC key on curve P-256K. Returns the key id and the SubjectPublicKeyInfo DER bytes.</summary>
    procedure CreateSecp256k1Key(KeyName: Text; HsmProtected: Boolean; var KeyId: Text; var PublicKeyInfo: List of [Integer])
    var
        Body: JsonObject;
        KeyOps: JsonArray;
        Response: JsonObject;
        BodyText: Text;
    begin
        if HsmProtected then
            Body.Add('kty', 'EC-HSM')
        else
            Body.Add('kty', 'EC');
        Body.Add('crv', 'P-256K');
        KeyOps.Add('sign');
        KeyOps.Add('verify');
        Body.Add('key_ops', KeyOps);
        Body.WriteTo(BodyText);
        Response := SendRequest('POST', VaultUrl + '/keys/' + KeyName + '/create?' + ApiVersionTxt, BodyText);
        ReadKey(Response, KeyId, PublicKeyInfo);
    end;

    procedure GetPublicKey(KeyId: Text; var PublicKeyInfo: List of [Integer])
    var
        Response: JsonObject;
        ReturnedKeyId: Text;
    begin
        Response := SendRequest('GET', KeyId + '?' + ApiVersionTxt, '');
        ReadKey(Response, ReturnedKeyId, PublicKeyInfo);
    end;

    /// <summary>Signs a SHA-256 digest with ES256K and returns the signature in DER form, as ZATCA expects.</summary>
    procedure SignDigest(KeyId: Text; Digest: List of [Integer]; var SignatureDer: List of [Integer])
    var
        Body: JsonObject;
        Response: JsonObject;
        Token: JsonToken;
        BodyText: Text;
        Raw: List of [Integer];
    begin
        Body.Add('alg', 'ES256K');
        Body.Add('value', Bytes.Base64ToBase64Url(Bytes.ToBase64(Digest)));
        Body.WriteTo(BodyText);
        Response := SendRequest('POST', KeyId + '/sign?' + ApiVersionTxt, BodyText);
        Response.Get('value', Token);
        Bytes.FromBase64(Bytes.Base64UrlToBase64(Token.AsValue().AsText()), Raw);
        Der.EcdsaRawToDer(Raw, SignatureDer);
    end;

    local procedure ReadKey(Response: JsonObject; var KeyId: Text; var PublicKeyInfo: List of [Integer])
    var
        KeyToken: JsonToken;
        Token: JsonToken;
        X: List of [Integer];
        Y: List of [Integer];
    begin
        Response.Get('key', KeyToken);
        KeyToken.AsObject().Get('kid', Token);
        KeyId := Token.AsValue().AsText();
        KeyToken.AsObject().Get('x', Token);
        Bytes.FromBase64(Bytes.Base64UrlToBase64(Token.AsValue().AsText()), X);
        KeyToken.AsObject().Get('y', Token);
        Bytes.FromBase64(Bytes.Base64UrlToBase64(Token.AsValue().AsText()), Y);
        Der.Secp256k1PublicKeyInfo(X, Y, PublicKeyInfo);
    end;

    local procedure SendRequest(Method: Text; Url: Text; BodyText: Text): JsonObject
    var
        Client: HttpClient;
        Request: HttpRequestMessage;
        Response: HttpResponseMessage;
        Content: HttpContent;
        ContentHeaders: HttpHeaders;
        RequestHeaders: HttpHeaders;
        ResponseText: Text;
        Result: JsonObject;
    begin
        if not Initialized then
            Error(NotInitializedErr);
        Request.Method(Method);
        Request.SetRequestUri(Url);
        Request.GetHeaders(RequestHeaders);
        RequestHeaders.Add('Authorization', SecretStrSubstNo('Bearer %1', GetAccessToken()));
        if BodyText <> '' then begin
            Content.WriteFrom(BodyText);
            Content.GetHeaders(ContentHeaders);
            ContentHeaders.Remove('Content-Type');
            ContentHeaders.Add('Content-Type', 'application/json');
            Request.Content(Content);
        end;
        Client.Send(Request, Response);
        Response.Content().ReadAs(ResponseText);
        if not Response.IsSuccessStatusCode() then
            Error(KeyVaultErr, Response.HttpStatusCode(), ResponseText);
        Result.ReadFrom(ResponseText);
        exit(Result);
    end;

    local procedure GetAccessToken(): SecretText
    var
        Client: HttpClient;
        Content: HttpContent;
        ContentHeaders: HttpHeaders;
        Response: HttpResponseMessage;
        ResponseText: Text;
        Json: JsonObject;
        Token: JsonToken;
        ExpiresIn: Integer;
        Scope: Text;
    begin
        if (not AccessToken.IsEmpty()) and (CurrentDateTime() < TokenExpiresAt) then
            exit(AccessToken);
        Scope := ScopeTxt;
        // The client secret is not URL-encoded: SecretText cannot pass through TypeHelper.UrlEncode, and
        // Entra-generated secrets only use letters, digits and ~ . _ - (all URL-unreserved characters).
        Content.WriteFrom(SecretStrSubstNo('grant_type=client_credentials&client_id=%1&client_secret=%2&scope=%3', ClientId, ClientSecret, Scope));
        Content.GetHeaders(ContentHeaders);
        ContentHeaders.Remove('Content-Type');
        ContentHeaders.Add('Content-Type', 'application/x-www-form-urlencoded');
        Client.Post(StrSubstNo(TokenUrlTxt, TenantId), Content, Response);
        if not Response.IsSuccessStatusCode() then
            Error(TokenErr, Response.HttpStatusCode());
        Response.Content().ReadAs(ResponseText);
        Json.ReadFrom(ResponseText);
        Json.Get('access_token', Token);
        AccessToken := Token.AsValue().AsText();
        Json.Get('expires_in', Token);
        ExpiresIn := Token.AsValue().AsInteger();
        TokenExpiresAt := CurrentDateTime() + (ExpiresIn - 300) * 1000;
        exit(AccessToken);
    end;
}
