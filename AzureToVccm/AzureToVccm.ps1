using namespace System.Net

# Input binding: req (HTTP trigger)
param($Request, $TriggerMetadata)

# Config
$vaultName = "my-vault-name"          # replace
$keyName   = "app-key-$(Get-Random -Minimum 1000 -Maximum 9999)"
$apiVersion = "7.4"

# Acquire token via Managed Identity for Key Vault
$imdsUri = "http://169.254.169.254/metadata/identity/oauth2/token?api-version=2018-02-01&resource=https://vault.azure.net"
$tokenResp = Invoke-RestMethod -Method Get -Uri $imdsUri -Headers @{ Metadata = 'true' }
$accessToken = $tokenResp.access_token

# Build create key request for HSM-backed RSA
$createUrl = "https://$vaultName.vault.azure.net/keys/$keyName/create?api-version=$apiVersion"
$body = @{
    kty = "RSA-HSM"
    key_size = 2048
} | ConvertTo-Json

$response = Invoke-RestMethod -Method Post -Uri $createUrl -Headers @{ Authorization = "Bearer $accessToken" } -Body $body -ContentType "application/json"

# Return created key info
$status = [HttpStatusCode]::OK
$respBody = @{
    keyName = $response.key.kid
    created = $response.attributes.created
} | ConvertTo-Json

Push-OutputBinding -Name Response -Value ([HttpResponseContext]@{
    StatusCode = $status
    Body = $respBody
})