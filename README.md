# TravelMap Studio · iOS MVP 0.1

A native SwiftUI prototype for creating short animated map travel stories. Uses
iOS 17+, iPhone portrait UI, in-app preview and local MP4 export. No backend,
account, map-token subscription, analytics SDK, ads or cloud upload by the app.
The prototype includes English/German/Arabic strings and a small offline map.

## Build
Requires a Mac with a compatible Xcode (iOS 17 minimum deployment), XcodeGen,
and an iOS simulator or physical iPhone. The provisional bundle ID is
`app.travelmap.studio`. No Apple signing credentials are included.

```sh
brew install xcodegen
xcodegen generate
open TravelMapStudio.xcodeproj
```

Choose the TravelMapStudio scheme and an iPhone destination. Set your Apple
development team for a physical device. The included GitHub Actions workflow
builds, runs unit tests and performs an unsigned Release build on macOS; it must
be run in your repository. No .xcodeproj is committed. A fresh export is a silent
H.264 MP4 at 1080p (vertical, landscape or square); user can add authorized audio
in their own editor if desired.

## Try it
1. Open a sample trip or create a new trip.
2. Select up to 30 images with the system Photos picker; visible EXIF location and
   date become stops where available. Imported image copies are resized to 900px.
3. For photos lacking GPS, tap the stop and choose an included city or paste
   valid decimal coordinates. Rename, reorder or remove stops; sort by date.
4. Choose Midnight, Postcard or Sunset, 10–30 seconds and aspect ratio.
5. Play the preview; review the explicit privacy warning; render and share MP4
   using Apple's standard share sheet. Requires at least two mapped stops.

## Architecture
- App/: app entry and local store injection.
- Models/: Codable Trip/Stop, coordinate validation/Haversine, anti-meridian
  route math, offline country geometry and city shortcut list.
- Services/: local JSON/photo persistence, selected photo importer with ImageIO,
  shared preview/export frame renderer, AVAssetWriter exporter.
- Views/: SwiftUI home, editor, manual coordinate form, animation and export.
- Resources/: original app icon, localization, map data, Info.plist and
  privacy manifest. Natural Earth low-resolution map data is public domain;
  includes land outlines only, not a geographic or political authority.
- Tests/: pure model, persistence serialization and route math unit tests.
- Docs/: privacy behavior, localization notes, next launch milestone.

## Validation status
The source is statically parsed and configuration/assets validated in Linux.
No iOS SDK, signing certificate, Xcode or simulator is available on that
computer. SwiftUI type-checking, AVAssetWriter orientation/encode, VoiceOver,
real GPS metadata import, RTL, device performance and native export playback
must be tested on a Mac/physical iPhone before production or App Store submission.
The included CI workflow is provided for that verification; results are not
claimed until it actually runs.

## Deliberate scope limits
The map is schematic and connects known locations with straight segments;
not a road-routing service, terrain model, or live GPS tracker. No watermark
removal, payment, subscription, 4K, GPX/flight search, or social integrations in
0.1; these are possible product milestones, not active features. The photo
picker may require the OS to retrieve iCloud originals. Location rounding is
not anonymization. Files that users explicitly share are controlled by the
destination. Refer to Docs/PRIVACY.md.
