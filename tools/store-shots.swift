// Builds the App Store images (1320 x 2868, the 6.9-inch iPhone size) from raw simulator screenshots.
//   swift tools/store-shots.swift <raw folder> <output folder>
// The raw folder holds en/ and es/, each with near-miss, overview, painting, setup and welcome .png.
import AppKit

let W: CGFloat = 1320
let H: CGFloat = 2868
let raw = URL(fileURLWithPath: CommandLine.arguments[1])
let out = URL(fileURLWithPath: CommandLine.arguments[2])

let ink = NSColor(srgbRed: 0.11, green: 0.08, blue: 0.06, alpha: 1)
let orange = NSColor(srgbRed: 1.0, green: 0.35, blue: 0.12, alpha: 1)
let muted = NSColor(srgbRed: 0.43, green: 0.38, blue: 0.36, alpha: 1)

struct Shot {
    let file: String
    let title: String
    let accent: String
    let caption: String
}

let shots: [String: [Shot]] = [
    "en": [
        Shot(file: "near-miss", title: "You almost met.", accent: "almost", caption: "300 m apart, on the same day, years before."),
        Shot(file: "overview", title: "How many times were you a few streets apart?", accent: "a few streets", caption: "Near Miss counts them from your photos."),
        Shot(file: "painting", title: "Your map, painted year by year.", accent: "year by year", caption: "Both trails, in the order they happened."),
        Shot(file: "setup", title: "Two phones. No server.", accent: "No server.", caption: "You send each other a small file. That is all."),
        Shot(file: "welcome", title: "Your photos never leave your iPhone.", accent: "never leave", caption: "Only the date and the place are read, on device."),
    ],
    "es": [
        Shot(file: "near-miss", title: "Estuvieron así de cerca.", accent: "así", caption: "A 300 m, el mismo día, años antes de conocerse."),
        Shot(file: "overview", title: "¿Cuántas veces estuvieron a unas calles?", accent: "a unas calles", caption: "Near Miss las cuenta a partir de sus fotos."),
        Shot(file: "painting", title: "Su mapa, pintado año por año.", accent: "año por año", caption: "Los dos recorridos, en el orden en que pasaron."),
        Shot(file: "setup", title: "Dos teléfonos. Ningún servidor.", accent: "Ningún servidor.", caption: "Se mandan un archivo pequeño. Nada más."),
        Shot(file: "welcome", title: "Tus fotos no salen de tu iPhone.", accent: "no salen", caption: "Solo se leen la fecha y el lugar, en el teléfono."),
    ],
]

func serif(_ size: CGFloat, italic: Bool = false) -> NSFont {
    var descriptor = NSFont.systemFont(ofSize: size, weight: .regular).fontDescriptor.withDesign(.serif)!
    if italic { descriptor = descriptor.withSymbolicTraits(.italic) }
    return NSFont(descriptor: descriptor, size: size)!
}

func render(_ shot: Shot, lang: String, index: Int) throws {
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    // No alpha channel: the App Store rejects images that have one.
    let ctx = CGContext(
        data: nil, width: Int(W), height: Int(H), bitsPerComponent: 8, bytesPerRow: 0,
        space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
    )!
    // Work with y pointing down, like a page.
    ctx.translateBy(x: 0, y: H)
    ctx.scaleBy(x: 1, y: -1)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: true)

    // Warm white paper with a peach glow behind the phone.
    let paper = CGGradient(colorsSpace: space, colors: [
        CGColor(srgbRed: 1, green: 0.992, blue: 0.98, alpha: 1), CGColor(srgbRed: 1, green: 0.93, blue: 0.86, alpha: 1),
    ] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(paper, start: .zero, end: CGPoint(x: 0, y: H), options: [])
    let glow = CGGradient(colorsSpace: space, colors: [
        CGColor(srgbRed: 1, green: 0.42, blue: 0.14, alpha: 0.55), CGColor(srgbRed: 1, green: 0.42, blue: 0.14, alpha: 0),
    ] as CFArray, locations: [0, 1])!
    ctx.drawRadialGradient(glow, startCenter: CGPoint(x: W / 2, y: 1500), startRadius: 0, endCenter: CGPoint(x: W / 2, y: 1500), endRadius: 1050, options: [])

    // Headline, with one phrase in orange italics.
    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = .center
    paragraph.lineHeightMultiple = 0.92
    let size: CGFloat = shot.title.count > 30 ? 118 : 136
    let title = NSMutableAttributedString(string: shot.title, attributes: [
        .font: serif(size), .foregroundColor: ink, .paragraphStyle: paragraph, .kern: -size * 0.012,
    ])
    let accent = (shot.title as NSString).range(of: shot.accent)
    if accent.location != NSNotFound {
        title.addAttributes([.font: serif(size, italic: true), .foregroundColor: orange], range: accent)
    }
    let titleBox = CGRect(x: 90, y: 0, width: W - 180, height: 1000)
    let titleHeight = title.boundingRect(with: titleBox.size, options: [.usesLineFragmentOrigin]).height
    let caption = NSAttributedString(string: shot.caption, attributes: [
        .font: NSFont.systemFont(ofSize: 46, weight: .medium), .foregroundColor: muted, .paragraphStyle: paragraph,
    ])
    let captionHeight = caption.boundingRect(with: titleBox.size, options: [.usesLineFragmentOrigin]).height
    let phoneTop: CGFloat = 760
    let top = (phoneTop - titleHeight - captionHeight - 34) / 2 + 30
    title.draw(with: CGRect(x: 90, y: top, width: W - 180, height: titleHeight + 10), options: [.usesLineFragmentOrigin])
    caption.draw(with: CGRect(x: 90, y: top + titleHeight + 34, width: W - 180, height: captionHeight + 10), options: [.usesLineFragmentOrigin])

    // The phone: a dark frame around the screenshot, running off the bottom edge.
    let url = raw.appendingPathComponent(lang).appendingPathComponent(shot.file + ".png")
    guard let image = NSImage(contentsOf: url)?.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
        throw NSError(domain: "store-shots", code: 1, userInfo: [NSLocalizedDescriptionKey: "Missing \(url.path)"])
    }
    let width: CGFloat = 1010
    let height = width * CGFloat(image.height) / CGFloat(image.width)
    let screen = CGRect(x: (W - width) / 2, y: phoneTop, width: width, height: height)
    let frame = screen.insetBy(dx: -22, dy: -22)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: 50), blur: 110, color: CGColor(srgbRed: 0.35, green: 0.12, blue: 0, alpha: 0.5))
    ctx.addPath(CGPath(roundedRect: frame, cornerWidth: 152, cornerHeight: 152, transform: nil))
    ctx.setFillColor(CGColor(srgbRed: 0.09, green: 0.08, blue: 0.08, alpha: 1))
    ctx.fillPath()
    ctx.restoreGState()
    ctx.saveGState()
    ctx.addPath(CGPath(roundedRect: screen, cornerWidth: 132, cornerHeight: 132, transform: nil))
    ctx.clip()
    // Images draw upside down in a flipped context: flip back just for this one.
    ctx.translateBy(x: 0, y: screen.maxY + screen.minY)
    ctx.scaleBy(x: 1, y: -1)
    ctx.interpolationQuality = .high
    ctx.draw(image, in: screen)
    ctx.restoreGState()
    NSGraphicsContext.restoreGraphicsState()

    let flat = NSBitmapImageRep(cgImage: ctx.makeImage()!)
    let folder = out.appendingPathComponent(lang)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try flat.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent("\(index + 1)-\(shot.file).png"))
}

for (lang, list) in shots {
    for (index, shot) in list.enumerated() {
        try render(shot, lang: lang, index: index)
    }
}
