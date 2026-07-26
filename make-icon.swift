// DayGlanceのアプリアイコンをCoreGraphicsで生成する
// 使い方: swift make-icon.swift <出力先.png>
import AppKit

let outPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon-1024.png"

let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024,
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
let ctx = NSGraphicsContext(bitmapImageRep: rep)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = ctx

// macOS標準スタイル: 1024キャンバス中央に824pxのスクワークル＋影
let squircle = NSBezierPath(
    roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824),
    xRadius: 185, yRadius: 185)

let shadow = NSShadow()
shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
shadow.shadowOffset = NSSize(width: 0, height: -14)
shadow.shadowBlurRadius = 28
shadow.set()
NSColor(calibratedRed: 0.10, green: 0.10, blue: 0.30, alpha: 1).setFill()
squircle.fill()
NSShadow().set()  // 影を解除

// 背景グラデーション（下: 深い藍 → 上: 明るめのインディゴ）
NSGradient(colors: [
    NSColor(calibratedRed: 0.09, green: 0.09, blue: 0.26, alpha: 1),
    NSColor(calibratedRed: 0.28, green: 0.30, blue: 0.72, alpha: 1),
])!.draw(in: squircle, angle: 90)

squircle.addClip()  // 以降の描画はスクワークル内に限定

// 時間の目盛り線
NSColor.white.withAlphaComponent(0.20).setFill()
for y in stride(from: 260, through: 800, by: 135) {
    NSRect(x: 210, y: CGFloat(y), width: 604, height: 7).fill()
}

// 予定ブロック（角丸・タイムライン風）
func block(_ rect: NSRect, _ color: NSColor) {
    color.setFill()
    NSBezierPath(roundedRect: rect, xRadius: 22, yRadius: 22).fill()
    color.blended(withFraction: 0.35, of: .white)!.setFill()
    NSBezierPath(
        roundedRect: NSRect(x: rect.minX, y: rect.minY, width: 16, height: rect.height),
        xRadius: 8, yRadius: 8
    ).fill()
}
block(NSRect(x: 210, y: 620, width: 430, height: 115),
      NSColor(calibratedRed: 0.35, green: 0.78, blue: 0.55, alpha: 1))   // 緑
block(NSRect(x: 210, y: 285, width: 300, height: 115),
      NSColor(calibratedRed: 0.98, green: 0.72, blue: 0.30, alpha: 1))   // オレンジ
block(NSRect(x: 545, y: 285, width: 270, height: 115),
      NSColor(calibratedRed: 0.42, green: 0.66, blue: 0.98, alpha: 1))   // 空色

// 現在時刻ライン（赤）＋左端の丸
let red = NSColor(calibratedRed: 1.0, green: 0.36, blue: 0.36, alpha: 1)
red.setFill()
NSRect(x: 176, y: 512, width: 672, height: 12).fill()
NSBezierPath(ovalIn: NSRect(x: 152, y: 490, width: 56, height: 56)).fill()

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!
    .write(to: URL(fileURLWithPath: outPath))
print("wrote \(outPath)")
