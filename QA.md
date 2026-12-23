# StormFeather — QA report (23 Dec 2026)

## Build identity
- Xcode 27.3, SDK 27.3, minimum deployment iOS 18.0. Installed simulator runtime used: iOS 26.5; iOS 18 runtime not available, so not tested.
- Product/display name StormFeather; exact Bundle ID com.rainpetrel.stormfeather; Info.plist MinimumOSVersion 18.0, encryption flag false, PrivacyInfo.xcprivacy installed. Network SDKs/permissions absent. Release binary inspected for sample/debug strings: none found. No signing or publication.
- Original AI-designed icon rendered as opaque 1024×1024 PNG; width, height and no alpha verified with sips.

## Developer verification
Initial Debug simulator and Release simulator/device builds all succeeded. Initial unit 4/4 and UI 1/1 passed on iPhone 17e (iOS 26.5). UI test performed onboarding, invalid locality alert, successful start, rapid two-bird tally, relaunch, detail, Compass species tally, Kit and achievements. 
Following source review, strengthened storage read failure distinction, timestamped unique corruption archive, English write errors preserving previous snapshot, and confirmation on edited species cancellation. Added failed-write regression. Following compact QA defect, pinned the tally controls in a keyboard-aware bottom dock and added a direct immediate-count assertion in the final UI test.
## Final exact-source build and tests: PASS
- Debug simulator build and XCTest suite: 5 unit tests + 1 UI test, zero failures, iPhone 17e iOS 26.5. UI 52.482 seconds. Tests cover wind math and filter, invalid ranges and duplicate/missing references, persisted outings/sightings/catalog edits/deletion and awards, corrupt archive/read-only, failed write preserving previous snapshot with fixed English error. Final UI verified invalid form, start, keyboard-active dock + value becomes 2, Save, relaunch, actual count in detail, Compass and Kit, unsaved species cancellation (Keep editing retains typed draft; Discard removes it), achievements.
- Initial final regression correctly showed the destructive discard popover but iOS26 hid the role-cancel "Keep editing" action (AX evidence saved). Removed the native cancel role from the explicit no-op Keep editing action, keeping destructive confirmation intact. Final full rerun passed on the revised exact source. Independent compact/full CRUD and fresh XR Release tests preceded this one final confirmation-action presentation refinement; actual modern regression directly verifies it.
- Exact-source Release simulator build and unsigned generic iPhone device Release build passed again after final species confirmation refinement. Actual final plist and binary inspected: minimum 18.0, exact identifier, no Debug/sample literals, privacy manifest present.

## Independent QA
- Compact iPhone SE, iOS 26.5. Before fix, wind menu first option could be clipped by the keyboard; tapping Done made selection work. First full outing recorded repeated Sparrow and Gull entries, proving grouping. A genuine count-row defect was found: Form scrolling could place the + row behind the navigation bar while keyboard remained open. Taps could appear hittable but leave S/Calm counts at 1. The QA agent corrected those records through actual UI, then verified NE 5, S 5, Calm 4, total 14, two species, filtered NE total and all three outings. Positive comparison scenario passed (69.0s); evidence `QA-SE-adjust.xcresult`.
- Correction: pinned count with +/- and numeric field in a keyboard-aware bottom safe-area inset outside the scrolling Form, species Return dismisses keyboard, top Save remains available. On revised exact source, independent compact regression typed existing Sparrow with keyboard active, tapped + twice; actual field value became 3, Save and relaunch showed persisted ×3. Passed 31.6s. Full checklist/CRUD follow-up passed 144.5s: duplicate-name validation, new species, search/no-results, rename, prevent used deletion, delete unused, journal filter, outing/sighting edits, delete sighting/outing, 24-hour preference and awards. Two tests passed, zero failures, `QA-SE-dock-edit.xcresult`.
- XR-sized iPhone 11, iOS 26.5: clean corrected Release UI smoke passed (13.4s). Two welcome slides, no sample button, empty Field/Journal/Compass and usable Kit; `QA-11-release.xcresult`.
- Large Dynamic Type compact screenshot: title and Start CTA readable. Horizontal checklist label wraps at large type; native search placeholder is darker than ideal. Both remain functional; minor appearance only, not hidden/blocked. Full VoiceOver traversal not performed.
- One native SwiftUI `Invalid frame dimension (negative or non-finite)` UI-test warning appeared when the keyboard opened in both Tally and plain Species forms. Source inspection found no app-computed negative or nonfinite frame sizes; shared native keyboard toolbar/layout likely involved, not conclusively proven. Corrected count, save and subsequent edit actions passed. No speculative change was made to the verified dock.
- Corrupt archive/read-only and failed-write behavior verified in developer unit tests with synthetic files; independent QA source reviewed them but did not damage a real notebook.

## Known limitations
Physical-device signing and App Store submission not performed; deployment iOS 18 runtime untested, as no compatible iOS 18 simulator is installed. QA performed actual interactions only where noted; untested or interrupted harness checks are not treated as successful.

## Artifacts
`QA/evidence` contains developer and independent QA build/test logs, screenshots and selected actual result bundles. DerivedData and temporary build products are not included.

Repository packaging: QA evidence (logs, screenshots and result bundles) is retained locally under `QA/` and intentionally excluded from public source control.

## iPhone-only destination compatibility — 2026-12-23
- Xcode build settings verified for the app target in Debug and Release: TARGETED_DEVICE_FAMILY = 1 (iPhone), SUPPORTED_PLATFORMS = iphoneos iphonesimulator, SUPPORTS_MACCATALYST = NO, SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD = NO, SUPPORTS_XR_DESIGNED_FOR_IPHONE_IPAD = NO. Original bundle ID and iOS 18.0 deployment target retained.
- Exact intended revision: simulator Release build **PASS**; unsigned generic iPhone Release build **PASS**; both generated Info.plist UIDeviceFamily = [1]. No native iPad destination is declared. Xcode can list iPad as an executable compatibility destination even for an iPhone-only app.
- Independent compatibility check, iPad Air 11-inch (M4), iOS 26.5 simulator: exact unmodified Release app installed, launched and relaunched alive; core interaction flow **PASS** (37.055s): outing, species tally count, relaunch, wind compass and kit settings. No crash observed in these paths.
- This is simulator compatibility smoke/interaction testing, not native iPad layout validation, exhaustive crash assurance, physical iPad testing, an iOS 18 runtime run (not installed), or App Store review. Temporary build and test outputs are not added to source control.
