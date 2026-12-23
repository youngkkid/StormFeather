# Storm Feather
StormFeather is an offline birdwatching field notebook. Start an outing with a typed locality and observed weather/wind, tally identified species and individuals, close or edit the outing, and review the actual counts in a descriptive directional wind compass. It never obtains GPS location, identifies species automatically, or predicts weather.

## Open and run
Open `StormFeather.xcodeproj`, select the shared **StormFeather** scheme and an iPhone simulator. Deployment target iOS 18.0; Xcode 27.3 used for build. Exact Bundle ID `com.rainpetrel.stormfeather`, display name StormFeather. Set your own Development Team when building for a physical device.
```sh
xcodebuild -project StormFeather.xcodeproj -scheme StormFeather -configuration Debug -destination 'generic/platform=iOS Simulator' -derivedDataPath /tmp/stormfeather-debug CODE_SIGNING_ALLOWED=NO build
xcodebuild -project StormFeather.xcodeproj -scheme StormFeather -configuration Release -destination 'generic/platform=iOS' -derivedDataPath /tmp/stormfeather-release CODE_SIGNING_ALLOWED=NO build
```

## Structure
- `Models/BirdModels.swift`: normalized outing/sighting/species domain, validation, progress and descriptive compass math.
- `ViewModels/ExpeditionStore.swift`: observable MVVM state; atomic local JSON, stable identifiers, capacity constraints and corruption recovery. If corruption is detected, the original is preserved, a `.corrupt` copy attempted and editing disabled.
- `Views`: dusk field-deck UI, forms, journal, checklist, directional comparisons, settings and achievements.
- `StormFeatherTests` and `StormFeatherUITests`: unit and runtime tests.
- `SPEC.md`: individual acceptance criteria. `QA.md` and `QA/evidence`: actual verification.

Debug includes an explicit sample outing button on first welcome. Release contains neither sample button nor sample population or isolated test mode. Tests use isolated debug storage; use a dedicated clean simulator for the Release onboarding smoke.

The privacy manifest declares the UserDefaults reason; only simple welcome and 24-hour display settings use UserDefaults. No collected app records, third-party dependencies, tracking or requested permissions. App icon is an original AI-designed 1024×1024 vector composition rendered to an opaque PNG; editable generation direction in `ICON_PROMPT.md`.

Privacy Policy: [public policy](https://youngkkid.github.io/ios-app-privacy-policies/storm-feather/). Open **Privacy Policy** in Settings/Field kit to view it in an in-app WKWebView, or **Read offline** for the exact bundled HTML without an internet request. The online viewer falls back to the bundled copy if the page cannot load. Only explicitly selected policy links make network requests, and documented external links open in the default browser. Saved app records are not sent to the website.
