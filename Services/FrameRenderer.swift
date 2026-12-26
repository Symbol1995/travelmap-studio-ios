import Foundation
import UIKit
import CoreGraphics

private struct Palette {
    let background: UIColor
    let water: UIColor
    let land: UIColor
    let borders: UIColor
    let primary: UIColor
    let secondary: UIColor
    let accent: UIColor
    let card: UIColor

    init(_ theme: StudioTheme) {
        switch theme {
        case .midnight:
            background = UIColor(hex: 0x102637); water = UIColor(hex: 0x173b50)
            land = UIColor(hex: 0x345766); borders = UIColor(hex: 0x527787)
            primary = UIColor(hex: 0xf2fbff); secondary = UIColor(hex: 0xb9d1da)
            accent = UIColor(hex: 0x84f2cc); card = UIColor(hex: 0x1d3c4d)
        case .postcard:
            background = UIColor(hex: 0xf6f1e7); water = UIColor(hex: 0xc3e6e9)
            land = UIColor(hex: 0xe9e0ca); borders = UIColor(hex: 0xc3b69e)
            primary = UIColor(hex: 0x173a47); secondary = UIColor(hex: 0x486873)
            accent = UIColor(hex: 0xd35440); card = UIColor(hex: 0xffffff)
        case .sunset:
            background = UIColor(hex: 0x2e1b45); water = UIColor(hex: 0x392c62)
            land = UIColor(hex: 0x70547f); borders = UIColor(hex: 0x9b7aa1)
            primary = UIColor(hex: 0xfff5e9); secondary = UIColor(hex: 0xe4c7da)
            accent = UIColor(hex: 0xffb06f); card = UIColor(hex: 0x4b345d)
        }
    }
}

private extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 255) / 255, green: CGFloat((hex >> 8) & 255) / 255,
                  blue: CGFloat(hex & 255) / 255, alpha: 1)
    }
}

/// Equirectangular view intended for stylized storytelling, not navigation.
private struct Viewport {
    let centerLon: Double
    let centerLat: Double
    let scale: Double
    let cosLat: Double
    let rect: CGRect

    init(points: [GeoPoint], rect: CGRect) {
        self.rect = rect
        let lons = RouteMath.unwrapped(points.map(\.longitude))
        let lats = points.map(\.latitude)
        let lonMin = lons.min() ?? -20, lonMax = lons.max() ?? 20
        let latMin = lats.min() ?? -20, latMax = lats.max() ?? 20
        centerLon = (lonMin + lonMax) / 2
        centerLat = (latMin + latMax) / 2
        cosLat = max(0.25, cos(centerLat * .pi / 180))
        let lonRange = max(6, (lonMax - lonMin) * 1.6) * cosLat
        let latRange = max(4, (latMax - latMin) * 1.6)
        scale = min(Double(rect.width) / lonRange, Double(rect.height) / latRange)
    }
    func project(lon: Double, lat: Double) -> CGPoint {
        CGPoint(x: rect.midX + CGFloat((lon - centerLon) * cosLat * scale),
                y: rect.midY - CGFloat((lat - centerLat) * scale))
    }
    func route(_ points: [GeoPoint]) -> [CGPoint] {
        zip(RouteMath.unwrapped(points.map(\.longitude)), points).map { project(lon: $0.0, lat: $0.1.latitude) }
    }
}

/// Same layout and drawing pipeline for low-resolution preview and HD export.
final class FrameRenderer {
    let trip: Trip
    let pixelSize: CGSize
    private let logicalSize: CGSize
    private let renderScale: CGFloat
    private let palette: Palette
    private let stops: [Stop]
    private let points: [CGPoint]
    private let mapRect: CGRect
    private let cardRect: CGRect
    private let viewport: Viewport
    private var photos: [UUID: UIImage] = [:]
    private var base: UIImage!
    private var flags: [UUID: String] = [:]
    private let offlineMap = OfflineWorld.countries

    init(trip: Trip, preview: Bool = false) {
        self.trip = trip
        logicalSize = trip.format.size
        renderScale = preview ? 1 / 3 : 1
        pixelSize = CGSize(width: logicalSize.width * renderScale, height: logicalSize.height * renderScale)
        palette = Palette(trip.theme)
        stops = trip.mappedStops
        switch trip.format {
        case .vertical:
            mapRect = CGRect(x: 86, y: 272, width: 864, height: 870)
            cardRect = CGRect(x: 86, y: 1172, width: 864, height: 370)
        case .landscape:
            mapRect = CGRect(x: 100, y: 220, width: 1050, height: 690)
            cardRect = CGRect(x: 1190, y: 220, width: 610, height: 690)
        case .square:
            mapRect = CGRect(x: 72, y: 220, width: 864, height: 470)
            cardRect = CGRect(x: 72, y: 716, width: 864, height: 232)
        }
        let locations = stops.compactMap(\.point)
        viewport = Viewport(points: locations, rect: mapRect)
        points = viewport.route(locations)
        for stop in stops {
            if let url = StudioFiles.photoURL(stop.imageFile),
               let image = UIImage(contentsOfFile: url.path) { photos[stop.id] = image }
            // Country is inferred from the original point only for a public country flag, not a city.
            if let p = stop.point, let c = OfflineWorld.country(at: p) {
                flags[stop.id] = OfflineWorld.flag(for: c.code)
            }
        }
        base = render { ctx in self.drawBackground(ctx) }
    }

    private func render(_ draw: (CGContext) -> Void) -> UIImage {
        let f = UIGraphicsImageRendererFormat()
        f.scale = 1
        f.opaque = true
        return UIGraphicsImageRenderer(size: pixelSize, format: f).image { renderer in
            let ctx = renderer.cgContext
            ctx.scaleBy(x: renderScale, y: renderScale)
            draw(ctx)
        }
    }

    private func rounded(_ rect: CGRect, _ radius: CGFloat, _ color: UIColor) {
        color.setFill()
        UIBezierPath(roundedRect: rect, cornerRadius: radius).fill()
    }
    private func type(_ text: String, _ rect: CGRect, fontSize: CGFloat, weight: UIFont.Weight = .regular,
                      color: UIColor, alignment: NSTextAlignment = .left, singleLine: Bool = false) {
        let p = NSMutableParagraphStyle()
        p.alignment = alignment
        p.lineBreakMode = singleLine ? .byTruncatingTail : .byWordWrapping
        let attrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: fontSize, weight: weight),
            .foregroundColor: color,
            .paragraphStyle: p
        ]
        let s = NSAttributedString(string: text, attributes: attrs)
        s.draw(with: rect, options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine], context: nil)
    }

    private func drawBackground(_ ctx: CGContext) {
        palette.background.setFill()
        ctx.fill(CGRect(origin: .zero, size: logicalSize))

        let titleLeft: CGFloat = trip.format == .landscape ? 100 : 86
        let titleW = logicalSize.width - titleLeft * 2 - 20
        type("TRAVELMAP  /  STUDIO", CGRect(x: titleLeft, y: 68, width: titleW, height: 45),
             fontSize: 24, weight: .heavy, color: palette.accent, singleLine: true)
        type(trip.title.isEmpty ? String(localized: "Untitled trip") : trip.title,
             CGRect(x: titleLeft, y: 120, width: titleW, height: 90),
             fontSize: trip.format == .landscape ? 62 : 54, weight: .bold, color: palette.primary, singleLine: true)
        if trip.format == .vertical {
            type(String(localized: "A journey worth sharing"), CGRect(x: titleLeft, y: 202, width: titleW, height: 46),
                 fontSize: 32, weight: .medium, color: palette.secondary, singleLine: true)
        }

        rounded(mapRect, 30, palette.water)
        ctx.saveGState()
        UIBezierPath(roundedRect: mapRect, cornerRadius: 30).addClip()
        let shift = (viewport.centerLon / 360).rounded()
        ctx.setLineWidth(1.7)
        palette.borders.setStroke()
        palette.land.setFill()
        for country in offlineMap {
            for ring in country.rings where ring.count > 3 {
                // Natural Earth polygons are split at the antimeridian; repeat the world near the route.
                for lap in [shift - 1, shift, shift + 1] {
                    guard let first = ring.first, first.count >= 2 else { continue }
                    let path = CGMutablePath()
                    path.move(to: viewport.project(lon: first[0] + lap * 360, lat: first[1]))
                    for p in ring.dropFirst() where p.count >= 2 {
                        path.addLine(to: viewport.project(lon: p[0] + lap * 360, lat: p[1]))
                    }
                    path.closeSubpath()
                    guard path.boundingBoxOfPath.intersects(mapRect) else { continue }
                    ctx.addPath(path)
                    ctx.drawPath(using: .fillStroke)
                }
            }
        }
        // Subtle full-route guide; progress route is drawn in the frame.
        if let first = points.first {
            let path = CGMutablePath()
            path.move(to: first); points.dropFirst().forEach { path.addLine(to: $0) }
            ctx.setStrokeColor(palette.accent.withAlphaComponent(0.25).cgColor)
            ctx.setLineWidth(8); ctx.setLineJoin(.round); ctx.setLineCap(.round)
            ctx.setLineDash(phase: 0, lengths: [12, 12])
            ctx.addPath(path); ctx.strokePath()
            ctx.setLineDash(phase: 0, lengths: [])
        }
        ctx.restoreGState()

        let captionY = mapRect.maxY - 43
        rounded(CGRect(x: mapRect.minX + 16, y: captionY, width: 240, height: 30), 12,
                palette.background.withAlphaComponent(0.8))
        type("Natural Earth · " + String(localized: "schematic map"),
             CGRect(x: mapRect.minX + 26, y: captionY + 4, width: 220, height: 25),
             fontSize: 15, weight: .medium, color: palette.secondary, singleLine: true)
    }

    private func imageFill(_ image: UIImage, in rect: CGRect) {
        guard image.size.width > 0, image.size.height > 0 else { return }
        let scale = max(rect.width / image.size.width, rect.height / image.size.height)
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        image.draw(in: CGRect(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2,
                              width: size.width, height: size.height))
    }

    func image(progress raw: Double) -> UIImage {
        let p = min(1, max(0, raw))
        return render { ctx in
            base.draw(in: CGRect(origin: .zero, size: logicalSize))
            let routeProgress = min(1, p / 0.90)
            let (index, fraction) = RouteMath.progress(routeProgress, count: points.count)
            let current = points.count <= 1 ? 0 : min(points.count - 1, index + (fraction >= 0.85 ? 1 : 0))
            ctx.saveGState()
            UIBezierPath(roundedRect: mapRect, cornerRadius: 30).addClip()
            if let first = points.first {
                let route = CGMutablePath()
                route.move(to: first)
                if points.count > 1 {
                    if index > 0 { for i in 1...index { route.addLine(to: points[i]) } }
                    let a = points[index], b = points[index + 1]
                    let t = CGFloat(fraction)
                    let marker = CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
                    route.addLine(to: marker)
                    ctx.setStrokeColor(palette.accent.cgColor)
                    ctx.setLineWidth(10); ctx.setLineCap(.round); ctx.setLineJoin(.round)
                    ctx.addPath(route); ctx.strokePath()
                    palette.accent.withAlphaComponent(0.22).setFill()
                    ctx.fillEllipse(in: CGRect(x: marker.x - 26, y: marker.y - 26, width: 52, height: 52))
                    palette.accent.setFill()
                    ctx.fillEllipse(in: CGRect(x: marker.x - 13, y: marker.y - 13, width: 26, height: 26))
                }
                for (i, point) in points.enumerated() {
                    let visited = i <= current
                    let size: CGFloat = i == current ? 30 : 20
                    (visited ? palette.accent : palette.secondary).setFill()
                    ctx.fillEllipse(in: CGRect(x: point.x - size / 2, y: point.y - size / 2, width: size, height: size))
                    palette.background.setFill()
                    ctx.fillEllipse(in: CGRect(x: point.x - 5, y: point.y - 5, width: 10, height: 10))
                    // Only the active location is labelled on-map to keep small routes readable.
                    if i == current {
                        let labelWidth: CGFloat = min(310, mapRect.width - 40)
                        let x = min(max(point.x - labelWidth / 2, mapRect.minX + 18), mapRect.maxX - labelWidth - 18)
                        let y = max(mapRect.minY + 18, point.y - 76)
                        rounded(CGRect(x: x, y: y, width: labelWidth, height: 48), 17, palette.background)
                        type(stops[i].name, CGRect(x: x + 12, y: y + 9, width: labelWidth - 24, height: 35),
                             fontSize: 25, weight: .semibold, color: palette.primary, alignment: .center, singleLine: true)
                    }
                }
            }
            ctx.restoreGState()

            rounded(cardRect, 30, palette.card)
            guard !stops.isEmpty else {
                type(String(localized: "Add a location to begin"),
                     cardRect.insetBy(dx: 30, dy: 38), fontSize: 45, weight: .semibold, color: palette.primary)
                return
            }
            let stop = stops[current]
            let showPhoto = photos[stop.id] != nil && trip.format != .landscape
            let horizontal = trip.format != .landscape
            let pad: CGFloat = 28
            let textX = cardRect.minX + pad
            var textWidth = cardRect.width - pad * 2
            let headerSize: CGFloat = trip.format == .square ? 24 : 30
            let titleSize: CGFloat = trip.format == .square ? 34 : 50

            if let photo = photos[stop.id] {
                let photoRect: CGRect
                if horizontal {
                    let width = min(cardRect.width * 0.40, cardRect.height - 44)
                    photoRect = CGRect(x: cardRect.maxX - width - 18, y: cardRect.minY + 18,
                                       width: width, height: cardRect.height - 36)
                    textWidth -= width + 15
                } else {
                    photoRect = CGRect(x: cardRect.minX + pad, y: cardRect.minY + pad,
                                       width: cardRect.width - pad * 2, height: cardRect.height * 0.53)
                }
                ctx.saveGState()
                UIBezierPath(roundedRect: photoRect, cornerRadius: 22).addClip()
                imageFill(photo, in: photoRect)
                ctx.restoreGState()
            }
            var top = cardRect.minY + pad
            if !horizontal && photos[stop.id] != nil { top += cardRect.height * 0.53 + 20 }
            let final = p >= 0.92
            let label = final ? String(localized: "TRIP COMPLETE") :
                String(format: String(localized: "STOP %lld / %lld"), Int64(current + 1), Int64(stops.count))
            type(label, CGRect(x: textX, y: top, width: textWidth, height: 45), fontSize: headerSize,
                 weight: .heavy, color: palette.accent, singleLine: true)
            let flag = flags[stop.id] ?? ""
            let title = final ? String(localized: "What a journey!") : (flag.isEmpty ? stop.name : flag + " " + stop.name)
            type(title, CGRect(x: textX, y: top + 50, width: textWidth, height: 76),
                 fontSize: titleSize, weight: .bold, color: palette.primary, singleLine: true)
            let distance = NumberFormatter.localizedString(from: NSNumber(value: Int(trip.distanceKM.rounded())), number: .decimal)
            let meta = final
                ? String(format: String(localized: "%lld stops · ≈%@ km"), Int64(stops.count), distance)
                : stop.date.map { $0.formatted(date: .abbreviated, time: .omitted) } ??
                    String(localized: "My travel diary")
            type(meta, CGRect(x: textX, y: top + 122, width: textWidth, height: 44),
                 fontSize: trip.format == .square ? 25 : 31, weight: .medium, color: palette.secondary, singleLine: true)
            if trip.format == .vertical && !showPhoto {
                type("≈" + distance + " km", CGRect(x: textX, y: top + 204, width: textWidth, height: 76),
                     fontSize: 53, weight: .bold, color: palette.accent, singleLine: true)
            }

            // Progress and a quiet attribution footer inside social-video safe margins.
            let barY: CGFloat = trip.format == .vertical ? 1580 : (trip.format == .landscape ? 948 : 967)
            let bx = mapRect.minX, bw = logicalSize.width - bx * 2 - 25
            rounded(CGRect(x: bx, y: barY, width: bw, height: 8), 4, palette.secondary.withAlphaComponent(0.35))
            if p > 0 { rounded(CGRect(x: bx, y: barY, width: max(8, bw * CGFloat(p)), height: 8), 4, palette.accent) }
            type(String(localized: "Created with TravelMap Studio"),
                 CGRect(x: bx, y: barY + 24, width: bw, height: 42),
                 fontSize: 23, weight: .semibold, color: palette.secondary, alignment: .center, singleLine: true)
        }
    }
}
