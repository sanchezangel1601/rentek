# Android releases

The app version is the SemVer value in `pubspec.yaml`, for example
`version: 1.0.0+1`. The part before `+` is Android's `versionName`; the integer
after `+` is the base `versionCode`. Release automation overrides that integer
with the monotonically increasing GitHub Actions run number.

## Create and protect the upload key

Create the keystore outside this project (for example,
`%USERPROFILE%\.android\rentek-upload.jks`) and keep a secure offline backup:

```powershell
New-Item -ItemType Directory -Force "$env:USERPROFILE\.android" | Out-Null
keytool -genkeypair -v -keystore "$env:USERPROFILE\.android\rentek-upload.jks" `
  -keyalg RSA -keysize 2048 -validity 10000 -alias rentek
```

Never commit the keystore, passwords, or `android/key.properties`. For a local
signed build, set these process environment variables before running the build
script:

```powershell
$env:ANDROID_KEYSTORE_PATH = "$env:USERPROFILE\.android\rentek-upload.jks"
$env:ANDROID_KEY_ALIAS = "rentek"
$storePassword = Read-Host -AsSecureString "Keystore password"
$keyPassword = Read-Host -AsSecureString "Key password"
$storePointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($storePassword)
$keyPointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($keyPassword)
try {
  $env:ANDROID_KEYSTORE_PASSWORD = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($storePointer)
  $env:ANDROID_KEY_PASSWORD = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($keyPointer)
} finally {
  [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($storePointer)
  [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($keyPointer)
}
.\scripts\release-android.ps1
```

For a release build, also provide the production HTTPS API URL with
`-ApiBaseUrl https://api.example.com/api` or the `RENTEK_API_BASE_URL`
environment variable. The script rejects non-HTTPS URLs.

The script builds a minified, signed APK and AAB and copies them into
`dist\v<version>\`. It increments the build number for local builds unless a
number is provided with `-BuildNumber` or `BUILD_NUMBER`. GitHub Actions uses
its run number instead.

## GitHub Releases

Add these repository Actions secrets: `ANDROID_KEYSTORE_BASE64`,
`ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, and `ANDROID_KEY_PASSWORD`.
Also add the Actions variable `RENTEK_API_BASE_URL` with the production HTTPS
API base URL (for example `https://api.example.com/api`); the release workflow
requires it and embeds it in both artifacts.
Encode the keystore for the first secret without adding the resulting string to
the repository:

```powershell
[Convert]::ToBase64String(
  [IO.File]::ReadAllBytes("$env:USERPROFILE\.android\rentek-upload.jks")
)
```

Update `pubspec.yaml` and commit the change. To publish, configure the GitHub
`production` environment with required reviewers, then run **Actions → Android
release → Run workflow** and enter the SemVer without `v` (for example
`1.0.0`). The environment approval gates the job; after approval, it creates
the matching `v1.0.0` tag, builds, and publishes the GitHub Release. A matching
tag pushed manually also starts the build workflow.

To tag manually instead, use:

```powershell
git tag v1.0.0
git push origin v1.0.0
```

The workflow checks the tag against `pubspec.yaml`, builds both signed
artifacts, and publishes them with generated release notes and SHA-256
checksums. GitHub Releases is the configured internal distribution channel.
Firebase App Distribution and Play Console uploads are not enabled because
their project/app identifiers and credentials have not been provided.

Before a public Play Store release, replace the current `com.example.rentek`
Android application ID with the publisher's permanent unique ID. Changing it
after the first store release creates a different app and prevents in-place
upgrades.
