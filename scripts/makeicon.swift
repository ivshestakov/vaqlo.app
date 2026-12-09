// Рисует иконку sra4 (1024×1024 PNG) в стиле дизайн-системы «Терминал»:
// тёмный оливковый сквиркл, пиксельная надпись sra4 (Pixelify Sans), точка записи и волна.
// Запуск: swift scripts/makeicon.swift <out.png>   (обычно через scripts/makeicon.sh)
import AppKit
import CoreText

let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon-1024.png"
let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
let fontURL = root.appendingPathComponent("Resources/Fonts/PixelifySans-VF.ttf")
CTFontManagerRegisterFontsForURL(fontURL as CFURL, .process, nil)

func hex(_ s: String, _ a: CGFloat = 1) -> CGColor {
    let v = UInt32(s.dropFirst(), radix: 16)!
    return CGColor(srgbRed: CGFloat((v >> 16) & 0xff) / 255, green: CGFloat((v >> 8) & 0xff) / 255,
                   blue: CGFloat(v & 0xff) / 255, alpha: a)
}
// Токены (тёмная тема): inv/bg, ink, acc, acc2, rec.
let bgTop = hex("#363b29"), bgBottom = hex("#191b12")
let ink = hex("#eceacf"), acc = hex("#b3c463"), acc2 = hex("#8fa04a"), rec = hex("#ff6a3d")

let S = 1024
let ctx = CGContext(data: nil, width: S, height: S, bitsPerComponent: 8, bytesPerRow: 0,
                    space: CGColorSpace(name: CGColorSpace.sRGB)!,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!

// Сетка иконок macOS: тело 824×824 с отступом 100, скругление ~185, мягкая тень.
let body = CGRect(x: 100, y: 100, width: 824, height: 824)
let shape = CGPath(roundedRect: body, cornerWidth: 185, cornerHeight: 185, transform: nil)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 28, color: hex("#000000", 0.35))
ctx.addPath(shape); ctx.setFillColor(bgBottom); ctx.fillPath()
ctx.restoreGState()

ctx.saveGState()
ctx.addPath(shape); ctx.clip()
let grad = CGGradient(colorsSpace: nil, colors: [bgTop, bgBottom] as CFArray, locations: [0, 1])!
ctx.drawLinearGradient(grad, start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])
// Тонкий внутренний кант, как обводка панелей.
ctx.addPath(CGPath(roundedRect: body.insetBy(dx: 6, dy: 6), cornerWidth: 179, cornerHeight: 179, transform: nil))
ctx.setStrokeColor(hex("#eceacf", 0.10)); ctx.setLineWidth(4); ctx.strokePath()

// Надпись sra4 пиксельным шрифтом.
let font = CTFontCreateWithName("Pixelify Sans" as CFString, 270, nil)
let boldFont = CTFontCreateCopyWithAttributes(font, 270, nil,
    CTFontDescriptorCreateWithAttributes([kCTFontVariationAttribute: [2003265652: 700]] as CFDictionary))
let attr = NSAttributedString(string: "sra4", attributes: [
    NSAttributedString.Key(kCTFontAttributeName as String): boldFont,
    NSAttributedString.Key(kCTForegroundColorAttributeName as String): ink,
])
let line = CTLineCreateWithAttributedString(attr)
let b = CTLineGetImageBounds(line, ctx)
ctx.textPosition = CGPoint(x: 512 - b.width / 2 - b.minX, y: 470)
CTLineDraw(line, ctx)

// Точка записи слева сверху, как индикатор REC.
let px = 28.0  // «пиксель» сетки для точек и волны
ctx.setFillColor(rec)
ctx.fill(CGRect(x: 214, y: 780, width: px * 2, height: px * 2))
ctx.fill(CGRect(x: 214 - px / 2, y: 780 + px / 2, width: px * 3, height: px))
ctx.fill(CGRect(x: 214 + px / 2, y: 780 - px / 2, width: px, height: px * 3))

// Пиксельная волна записи под надписью.
let heights: [Double] = [1, 2, 4, 3, 6, 4, 2, 5, 7, 5, 3, 4, 2, 3, 1]
let gap = 10.0, barW = 26.0
let total = Double(heights.count) * barW + Double(heights.count - 1) * gap
var x = 512 - total / 2
for (i, h) in heights.enumerated() {
    let hh = h * 17
    ctx.setFillColor(i % 2 == 0 ? acc : acc2)
    ctx.fill(CGRect(x: x, y: 330 - hh / 2, width: barW, height: max(hh, barW)))
    x += barW + gap
}
ctx.restoreGState()

let img = ctx.makeImage()!
let rep = NSBitmapImageRep(cgImage: img)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("OK: \(out)")
