# Release

The signed build is produced by `game-release.yml` in `lm203688/followdeck-ios`, which is the repository that holds the distribution certificate and the App Store Connect API key. The game repository stays free of secrets.

## What the lane does

1. Imports the distribution certificate into a throwaway keychain.
2. Calls the App Store Connect API with the project's API key to register `com.lixing.compileerrors` if it is new.
3. Issues an `IOS_APP_STORE` provisioning profile against every distribution certificate on the account, and installs it.
4. Archives with manual distribution signing, exports with `method: app-store-connect`, keeps the IPA as an artifact.
5. Uploads to TestFlight with `altool`.

Steps 1–4 pass. Step 5 stops at:

> Unable to find Apple ID for Bundle ID 'com.lixing.compileerrors'. Either create this app in App Store Connect first, or provide the Apple ID directly.

The App Store Connect API can read apps but cannot create one. Tested directly: `POST /v1/apps` with this project's key returns **403**, and the key already has enough scope to register bundle identifiers and issue profiles, so the refusal is the endpoint, not the credential. Creating the record is a web action:

1. appstoreconnect.apple.com → Apps → **+** → New App.
2. Platform: **iOS**.
3. Name: `Compile Errors: Field Notes`.
4. Primary language: **English (U.S.)**.
5. Bundle ID: `com.lixing.compileerrors` (already registered, appears in the picker).
6. SKU: `FIELDNOTES001`.

Then re-run `game-release` with `action=release`. The upload takes about three minutes and the build appears in TestFlight as build 1, version 1.0.

## After the first build

- TestFlight needs the export compliance question answered once (no encryption beyond Apple's).
- Category, price and availability come from `docs/AppStore.md`.
- Availability must exclude mainland China, and the education discount has to be set before the version is approved.
