// DayGlanceのアプリアイコンをCoreGraphicsで生成する
// 使い方: swift make-icon.swift <出力先.png>
// デザイン: 深いネイビーのスクワークルに、微かな目盛り線と
//           グローする「現在時刻ライン」だけを置いたミニマル構成
import AppKit

let outPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon-1024.png"

let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024,
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
let ctx = NSGraphicsContext(bitmapImageRep: rep)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = ctx

func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> NSColor {
    NSColor(calibratedRed: r, green: g, blue: b, alpha: a)
}

// macOS標準スタイル: 1024キャンバス中央に824pxのスクワークル＋影
let squircle = NSBezierPath(
    roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824),
    xRadius: 185, yRadius: 185)

let drop = NSShadow()
drop.shadowColor = NSColor.black.withAlphaComponent(0.35)
drop.shadowOffset = NSSize(width: 0, height: -14)
drop.shadowBlurRadius = 28
drop.set()
rgb(0.04, 0.05, 0.10).setFill()
squircle.fill()
NSShadow().set()

// 背景: 深いネイビーのグラデーション
NSGradient(colors: [rgb(0.035, 0.045, 0.095), rgb(0.10, 0.12, 0.22)])!
    .draw(in: squircle, angle: 90)
squircle.addClip()

// 微かな目盛り線
rgb(1, 1, 1, 0.10).setFill()
NSBezierPath(roundedRect: NSRect(x: 230, y: 641, width: 560, height: 10), xRadius: 5, yRadius: 5).fill()
NSBezierPath(roundedRect: NSRect(x: 230, y: 253, width: 400, height: 10), xRadius: 5, yRadius: 5).fill()

// 現在時刻ライン（グロー付き・赤→オレンジのグラデーション）
let lineRect = NSRect(x: 268, y: 444, width: 526, height: 16)
let linePath = NSBezierPath(roundedRect: lineRect, xRadius: 8, yRadius: 8)
let glow = NSShadow()
glow.shadowColor = rgb(1.0, 0.30, 0.36, 0.85)
glow.shadowOffset = .zero
glow.shadowBlurRadius = 48
glow.set()
rgb(1.0, 0.30, 0.40).setFill()
linePath.fill()
NSShadow().set()
NSGradient(colors: [rgb(1.0, 0.23, 0.36), rgb(1.0, 0.63, 0.30)])!.draw(in: linePath, angle: 0)

// 左端のドット
glow.shadowBlurRadius = 50
glow.set()
rgb(1.0, 0.30, 0.38).setFill()
NSBezierPath(ovalIn: NSRect(x: 178, y: 416, width: 72, height: 72)).fill()
NSShadow().set()

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!
    .write(to: URL(fileURLWithPath: outPath))
print("wrote \(outPath)")
