import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import Foundation

func appendChunk(type: String, payload: Data, to output: inout Data) {
    output.append(contentsOf: type.utf8)
    var size = UInt32(payload.count + 8).bigEndian
    withUnsafeBytes(of: &size) { output.append(contentsOf: $0) }
    output.append(payload)
}

let chunkIDs = [16: ["icp4", "ic11"], 32: ["icp5", "ic12"],
                128: ["ic07", "ic13"], 256: ["ic08", "ic14"], 512: ["ic09", "ic10"]]
var chunks = Data()
let sizes = [16, 32, 128, 256, 512]
let space = CGColorSpace(name: CGColorSpace.sRGB)!
for base in sizes {
    for scale in 1...2 {
        let size = base * scale
        let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
                            bytesPerRow: size * 4, space: space,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        let factor = CGFloat(size) / 1024
        ctx.scaleBy(x: factor, y: factor)
        func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) -> CGPath {
            CGPath(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerWidth: r, cornerHeight: r, transform: nil)
        }
        func fill(_ path: CGPath, _ color: CGColor) {
            ctx.setFillColor(color)
            ctx.addPath(path)
            ctx.fillPath()
        }
        ctx.addPath(box(68, 68, 888, 888, 200))
        ctx.clip()
        let blue = CGColor(srgbRed: 0.17, green: 0.40, blue: 0.68, alpha: 1)
        let navy = CGColor(srgbRed: 0.06, green: 0.13, blue: 0.26, alpha: 1)
        let gradient = CGGradient(colorsSpace: space, colors: [blue, navy] as CFArray, locations: [0, 1])!
        ctx.drawLinearGradient(gradient, start: CGPoint(x: 280,y: 1000), end: CGPoint(x: 780,y: 60), options: [.drawsBeforeStartLocation,.drawsAfterEndLocation])
        let frame = box(178, 302, 668, 418, 78)
        ctx.addPath(frame)
        ctx.setStrokeColor(CGColor(gray: 1, alpha: 0.94))
        ctx.setLineWidth(24)
        ctx.strokePath()
        for y in [568, 467] {
            for i in 0..<5 {
                fill(box(CGFloat(238 + 114*i), CGFloat(y), 91, 71, 15), CGColor(gray: 1, alpha: 0.96))
            }
        }
        let amber = CGColor(srgbRed: 1, green: 0.75, blue: 0.34, alpha: 1)
        fill(box(238, 368, 91, 65, 14), amber)
        fill(box(352, 368, 319, 65, 14), CGColor(gray: 1, alpha: 0.96))
        fill(box(694, 368, 91, 65, 14), amber)
        let png = NSMutableData()
        let out = CGImageDestinationCreateWithData(png, UTType.png.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(out, ctx.makeImage()!, nil)
        precondition(CGImageDestinationFinalize(out))
        appendChunk(type: chunkIDs[base]![scale - 1], payload: png as Data, to: &chunks)
    }
}
var icon = Data()
appendChunk(type: "icns", payload: chunks, to: &icon)
try icon.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
