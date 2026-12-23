# StormFeather — product specification
- Product/display: StormFeather · Bundle ID com.rainpetrel.stormfeather · English · iOS 18.0 minimum.
- A private offline birdwatching expedition notebook. Users identify birds themselves, type locality and observed weather/wind; the app does not identify species, access GPS, predict weather, or imply causation.
- Core flow: start field outing → add sightings with species/count/time/note → finish outing → revisit edit/history → compare counts by species and wind direction. No account, advertising, remote configs, sensitive permissions, app-data network access, or publication. Only the optional user-selected online privacy policy uses the web; bundled offline reading is available.
## Navigation and screens
| Screen | UI / actions | States |
|---|---|---|
| Field deck | open expedition status, start, quick tally, finish, open detail, checklist | no active outing |
| Journal | grouped chronologically, all/open/finished filter, select | no entries or matches |
| Outing editor | locality, start timestamp, weather, observed wind, notes; save/cancel | validation |
| Expedition detail | status, counts, observed conditions, editable sightings, edit/finish/delete outing | no sightings |
| Sighting tally editor | type/search species, select or create species, count +/- and keyboard field, time/note, save/cancel | missing/out-of-bounds |
| Species checklist | local catalog with search, create/rename/delete unused species, observed totals | no catalog / no matches |
| Wind compass | directional rose + all/one-outing filter, species tallies, outing comparison | no records, calm/unknown separated |
| Kit / Settings | toggle 24h time display, replay welcome, privacy, counts, awards shortcut | settings persisted |
| Achievements | earned/locked marks, progress thresholds | durable unlocked states |
Splash and onboarding have 2 slides, excluded from count. Tab bar Field / Journal / Compass / Kit, other screens via navigation/sheets. 
## Data
Outing UUID, locality trimmed 1–80 characters, start <= now, finish optional >= start and <= now, Weather one of Clear/Cloudy/Rain/Fog/Snow/Unknown; Wind eight directions/from N, NE, E, SE, S, SW, W, NW, Calm, Unknown; notes <=1000 chars; sightings nested. One open outing maximum. Edit start <= earliest sighting (and finish); finishing records current time, no restart. Delete with confirmation, removes its sightings, species catalog remains. At most 300 outings. Outings sorted latest start first.
Species UUID, trimmed name 1–70 chars, case-insensitive unique after whitespace normalization; limit 500 species. Add species from checklist or tally editor in same transaction. Edit name updates display for all references. Delete only unused species, confirmation. Search case-insensitive substring.
Sighting UUID, species reference, count integer 1–999, time between start and finish or present, note <=500 chars. Max 2,000 sightings total. Add, edit, delete confirmed. Rapid +/- and typed count. Aggregate counts by identity, not text; total birds = sum counts, unique species = distinct IDs. Count logs separately from birds. 
Storage atomic local JSON in Application Support. Validate loaded entries/references/capacity; on corrupted/unreadable file preserve original, attempt timestamped .corrupt backup, enter read-only mode with error; never silently reset/overwrite. Failed saves retain previous snapshot. UserDefaults only locale-independent 24h format and welcome status.
## Actual comparison
For selected outing(s), sum sighting counts under that outing's observed wind. Direction sectors N/NE/E/SE/S/SW/W/NW bar radial length = sector count/max positive directional count, zero empty. Calm and Unknown separate descriptive totals. Include explicit values and accessible text list; no prediction/correlation claim. Species list totals sorted descending, then alphabetic. Outing comparison total and unique species, sorted chronological. Example: 3 sparrows + 2 gulls recorded in NE outing, 5 gulls S outing, 4 sparrows Calm: directional NE=5, S=5, Calm=4, unique species=2, all birds=14. Filtering NE outing returns 5 total & 2 species. Empty data: explicit empty state. 
## Awards (earned permanently, progress capped at target)
First Expedition = 1 outing; Field Mark = 1 sighting; Watchful Ten = 10 birds counted; Three Voices = 3 distinct observed species; Closed Circuit = 3 completed outings; Wind Collector = 3 distinct recorded directional winds with at least one sighting (calm/unknown excluded). Award unlock transition animates once when Reduce Motion off.
## Design
Dusk field station: slate #101E2B, surface #203B47, teal #67CAC1, yellow #F5C85A, text #F1F5F3, warning #FFAA95. Dark surfaces, monospaced uppercase signal labels and bold rounded headings, custom abstract bird silhouette and compass, radial bars, vertical timeline entries, practical tally pad. No reuse of other app UI. Native tab/stack controls; large tap targets, dynamic type, VoiceOver labels, Reduce Motion, keyboard dismissal and always-visible form Save. 
Splash 0.85s feather silhouette opacity/offset, no percent. Welcome two pages (log expedition / interpret records). Debug-only explicit sample ledger seeded with actual example labels; no Release sample/test route. AppIcon: opaque 1024 PNG midnight slate, bold swept teal feather crossed by golden compass arc, simple high-contrast emblem without text.
## Acceptance
AC-01 clean Release starts empty, no demo action; AC-02 valid start and sighting persist after relaunch; AC-03 invalid locality/count/time/duplicates fail; AC-04 edit sightings/species/outing, delete with confirmation persists; AC-05 awards unlock once and remain after deletion; AC-06 example compass counts, tie ordering, empty group and filter; AC-07 compact/XR/modern layouts, dynamic type, keyboard-visible save; AC-08 Debug/Release build, deployment and privacy; AC-09 single active outing, finish locks bounds, no future start; AC-10 checklist search and unused delete; AC-11 corrupt original preserved, archive exists and save refused; AC-12 24h toggle changes actual time and persists. 
