# Privacy behavior
TravelMap Studio reads only items selected through the system photo picker. It
does not request full photo-library authorization, live location, contacts,
camera, tracking, or any account. Selected photos are re-encoded as reduced JPEGs
inside the app's local Application Support storage; GPS coordinates and optional
capture date are saved separately as editable stop metadata. The system Photos
picker can download iCloud originals at a user's request; the app makes no
network requests of its own.

The project folder is excluded from device backups. Deleting a trip removes its
saved metadata and imported copies, never the originals in Photos. Exports are
temporary local MP4 files; the user may explicitly share/save them through the
system share sheet. That destination's policies and backup settings then apply.

Coarse endpoints round first/last coordinates to one decimal degree; this is NOT
anonymization. Labels, dates and photos can still reveal locations. The export
screen displays a warning and preview before sharing. All distances are straight
line approximations from the displayed stop coordinates, not navigation data.

No third-party SDK, advertising, analytics or in-app purchases are included in
this prototype. Review App Store privacy details and required-reason APIs on the
target SDK before submitting. Automated backup exclusion should be verified on
hardware. Do not copy this engineering document verbatim as a legal privacy
policy; the final public policy needs to reflect actual release behavior.
