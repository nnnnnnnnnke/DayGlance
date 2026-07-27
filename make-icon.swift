// Imaのアプリアイコン「満ちる円」をCoreGraphicsで生成する
// 使い方: swift make-icon.swift <出力先.png> [t]
//   t = 1日の経過割合 0.0〜1.0（省略時 0.5 = 正午）。
//   円の上から金色が満ち、境界の金ラインが現在時刻を表す。
import AppKit

let args = CommandLine.arguments
let outPath = args.count > 1 ? args[1] : "AppIcon-1024.png"
let t: CGFloat = args.count > 2 ? CGFloat(Double(args[2]) ?? 0.5) : 0.5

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
rgb(0.10, 0.12, 0.18).setFill()
squircle.fill()
NSShadow().set()
NSGradient(colors: [rgb(0.09, 0.11, 0.17), rgb(0.12, 0.14, 0.21)])!
    .draw(in: squircle, angle: 90)
squircle.addClip()

// 円（未経過部分 = 暗いグレー）
let cx: CGFloat = 512, cy: CGFloat = 518, r: CGFloat = 300
let circle = NSBezierPath(ovalIn: NSRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
rgb(0.235, 0.255, 0.31).setFill()
circle.fill()

// 経過した時間ぶんだけ、上から金色が満ちる
let boundaryY = cy + r - (r * 2) * t
NSGraphicsContext.current?.saveGraphicsState()
circle.addClip()
rgb(0.78, 0.61, 0.36).setFill()
NSRect(x: cx - r, y: boundaryY, width: r * 2, height: cy + r - boundaryY).fill()
NSGraphicsContext.current?.restoreGraphicsState()

// 現在時刻の金ライン（円より少し長い）
let barHalf = r + 34
rgb(0.88, 0.69, 0.40).setFill()
NSBezierPath(
    roundedRect: NSRect(x: cx - barHalf, y: boundaryY - 19, width: barHalf * 2, height: 38),
    xRadius: 19, yRadius: 19
).fill()

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!
    .write(to: URL(fileURLWithPath: outPath))
print("wrote \(outPath) (t=\(t))")
