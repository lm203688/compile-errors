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

The lane now also takes a `build` input for `CFBundleVersion` (default `"2"`), so a rebuild does not need a workflow edit: `action=release`, `build=2`.

## Build 2 — 2.1.0 crash fix (2026-12-12)

Build 1 was rejected twice with `2.1.0 Performance: App Completeness — The app crashed after the initial launch`. Two uncatchable AVFoundation exceptions were reachable:

- `MeasureView.onAppear` called `Measurer.begin()` synchronously, so `AVAudioEngine.inputNode` was queried while the record permission was still undecided. That yields a zero-rate input format and `installTap` raises an Objective-C exception that `try` cannot catch.
- `AudioHub.start()` attached the player node on every start and never detached on stop, so re-entering a level crashed on the second attach.

The fix adds `ensurePermission()` (via `AVAudioApplication.requestRecordPermission()`) ahead of any engine work, validates `sampleRate > 0 && channelCount > 0` before `installTap`, and attaches the player once, reconnecting instead of re-attaching. Build number is 2.

## Resubmitting after a rejection

The version stays bound to the rejected submission, so `POST /v1/reviewSubmissionItems` returns `409 ITEM_PART_OF_ANOTHER_SUBMISSION` and the web "Resubmit to App Review" button stays disabled until the item is resolved. Either:

1. API: `PATCH /v1/reviewSubmissionItems/{itemId}` with `{"attributes":{"resolved":true}}`, then `PATCH /v1/reviewSubmissions/{submissionId}` with `{"attributes":{"submitted":true}}`.
2. Web: submission detail page → "Cancel submission" → version returns to "Prepare for Submission" → top-right "Add for Review" → open the draft drawer → "Submit for Review".

An empty leftover draft submission blocks the web "Add for Review"; delete it from the drawer first.

## Toolchain — Xcode 27 (2026-12-12)

`game-release.yml` now runs on the hosted `xcode-27` image and asserts the selected toolchain, so a build can no longer silently drop back to an older SDK:

- Step "Select newest usable Xcode" prints `Xcode 27.2` and `iPhoneOS SDK: 27.2`, and fails the job when the major version is below 27.
- Build 2 had been produced on `macos-15` (Xcode 26.3, `iphoneos26.3`), which is what triggered Apple's ITMS-90725 mail. That mail is a deadline notice for **April 2027** and does not block the version already in review — no re-submission was needed.

`project.yml` now writes `CFBundleVersion: "$(CURRENT_PROJECT_VERSION)"` instead of a literal. With a literal, the `build` input was ignored: the archive kept reporting the previous number and `altool` answered `409 ENTITY_ERROR.ATTRIBUTE.INVALID.DUPLICATE — The bundle version must be higher than the previously uploaded version`. Always read `CFBundleVersion` out of the exported IPA before blaming Apple for that 409.

## After the first build

- TestFlight needs the export compliance question answered once (no encryption beyond Apple's).
- Category, price and availability come from `docs/AppStore.md`.
- Availability must exclude mainland China, and the education discount has to be set before the version is approved.
