param(
    [string]$BuildNumber,
    [string]$ApiBaseUrl
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
Set-Location $projectRoot

$requiredSigningVariables = @(
    'ANDROID_KEYSTORE_PATH',
    'ANDROID_KEYSTORE_PASSWORD',
    'ANDROID_KEY_ALIAS',
    'ANDROID_KEY_PASSWORD'
)
foreach ($name in $requiredSigningVariables) {
    if ([string]::IsNullOrWhiteSpace([Environment]::GetEnvironmentVariable($name))) {
        throw "Missing required signing environment variable: $name"
    }
}
if (-not (Test-Path -LiteralPath $env:ANDROID_KEYSTORE_PATH -PathType Leaf)) {
    throw 'ANDROID_KEYSTORE_PATH does not point to an existing keystore file.'
}
if ([string]::IsNullOrWhiteSpace($ApiBaseUrl)) {
    $ApiBaseUrl = $env:RENTEK_API_BASE_URL
}
if ([string]::IsNullOrWhiteSpace($ApiBaseUrl)) {
    throw 'Set RENTEK_API_BASE_URL or pass -ApiBaseUrl with the production HTTPS API URL.'
}
try {
    $apiUri = [Uri]::new($ApiBaseUrl)
} catch [UriFormatException] {
    throw 'ApiBaseUrl must be an absolute HTTPS URL.'
}
if (-not $apiUri.IsAbsoluteUri -or $apiUri.Scheme -ne 'https') {
    throw 'ApiBaseUrl must be an absolute HTTPS URL.'
}
$ApiBaseUrl = $apiUri.AbsoluteUri.TrimEnd('/')

$pubspecPath = Join-Path $projectRoot 'pubspec.yaml'
$pubspec = [System.IO.File]::ReadAllText($pubspecPath, [System.Text.Encoding]::UTF8)
if ($pubspec -notmatch '(?m)^version:\s*(\d+\.\d+\.\d+)\+(\d+)\s*$') {
    throw 'pubspec.yaml version must use MAJOR.MINOR.PATCH+BUILD_NUMBER.'
}
$version = $Matches[1]
$currentBuildNumber = [int]$Matches[2]
if ([string]::IsNullOrWhiteSpace($BuildNumber)) {
    if (-not [string]::IsNullOrWhiteSpace($env:BUILD_NUMBER)) {
        $BuildNumber = $env:BUILD_NUMBER
    } else {
        $BuildNumber = [string]($currentBuildNumber + 1)
    }
}
if ($BuildNumber -notmatch '^\d+$' -or [int]$BuildNumber -lt 1) {
    throw 'BuildNumber must be a positive integer.'
}

flutter build apk --release --build-number $BuildNumber `
    "--dart-define=RENTEK_API_BASE_URL=$ApiBaseUrl"
if ($LASTEXITCODE -ne 0) { throw 'Signed APK build failed.' }
flutter build appbundle --release --build-number $BuildNumber `
    "--dart-define=RENTEK_API_BASE_URL=$ApiBaseUrl"
if ($LASTEXITCODE -ne 0) { throw 'Signed Android App Bundle build failed.' }

$updatedPubspec = [regex]::Replace(
    $pubspec,
    '(?m)^version:\s*\d+\.\d+\.\d+\+\d+\s*$',
    "version: $version+$BuildNumber",
    1
)
if ($updatedPubspec -eq $pubspec) {
    throw 'Could not persist the incremented Android build number.'
}
$utf8WithoutBom = [System.Text.UTF8Encoding]::new($false)
[System.IO.File]::WriteAllText($pubspecPath, $updatedPubspec, $utf8WithoutBom)

$releaseDirectory = Join-Path $projectRoot "dist\v$version"
New-Item -ItemType Directory -Path $releaseDirectory -Force | Out-Null
Copy-Item (Join-Path $projectRoot 'build\app\outputs\flutter-apk\app-release.apk') `
    (Join-Path $releaseDirectory "Rentek-v$version-release.apk") -Force
Copy-Item (Join-Path $projectRoot 'build\app\outputs\bundle\release\app-release.aab') `
    (Join-Path $releaseDirectory "Rentek-v$version-release.aab") -Force

Write-Output "Release artifacts for v$version (build $BuildNumber): $releaseDirectory"
