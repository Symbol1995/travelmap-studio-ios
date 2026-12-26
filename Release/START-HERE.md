# TravelMap Studio — App Store release handoff
Prepared for Khalid Ramze, 27 December 2026.

**Status:** source MVP 0.1, statically validated, not yet compiled with Xcode, signed, or submitted. The package is a complete handoff to finish and submit the release; it is NOT a signed IPA or a claim that review will pass.

## Copy this instruction to Grok
You have my App Store Connect access. Use the attached TravelMapStudio source and the Release folder to prepare the first release of TravelMap Studio under my existing developer account. Work only on this new app; do not alter any of my other apps or account-level settings. Read RELEASE-CHECKLIST.md, validate this source in a current Mac/Xcode environment, fix genuine build/runtime and submission blockers, and add in-app privacy/support links. Use the supplied localized metadata, actual simulator/device screenshots, and a working public privacy and support page. Launch as a free, no-ads, no-IAP app unless I explicitly choose otherwise. Do not invent contacts, sign declarations without checking, accept account-wide agreement changes, or make purchases. If any external access, credentials, legal decision, or permission is missing, report the exact blocker. Before submitting, report the tested build, verified URLs, privacy answers, screenshot set and App Store Connect record, and ask me for approval to submit for review. After my approval submit, verify review status, release after approval as instructed, and return the actual App Store link. If you have only App Store Connect access, coordinate the signing/build with my Mac or macOS CI; source ZIPs cannot be uploaded as an iOS binary.

## Included
- TravelMapStudio/: full native iOS 17+ SwiftUI source, original 1024px app icon, EN/DE/AR strings, offline map, manifest, XcodeGen, GitHub Actions, unit/export tests.
- Release/RELEASE-CHECKLIST.md: build, compliance, review, screenshots and submission requirements.
- Release/metadata.json: copy-ready listing fields, suggested free launch configuration, three localized screenshot overlay sets.
- Release/REVIEW-NOTES.txt: tester walkthrough.
- Release/website/travelmap-studio/: deployable static HTML drafts. Replace contact/operator markers with verified public support details and review policy before deploying. URLs are proposed, not live.
- Release/APPLE-REFERENCES.md: official Apple requirements.
