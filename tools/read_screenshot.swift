// Reads the text of a long screenshot (a forum thread, say) with the
// Vision framework, and cuts the screenshot into tiles to check it by eye.
//
//   swift tools/read_screenshot.swift <image> <out-dir> [tile-height]
//
// Writes into <out-dir>:
//   text.txt       every line read, top to bottom, as "y x | text"
//                  (pixels in the full image; x tells the forum's
//                  side column from the post body)
//   tile-NN.png    the screenshot in tiles of tile-height pixels (default
//                  1400), each with 120 pixels of the next, at half size
//   tiles.txt      the y range of each tile, to find a line's tile
//
// The text is Vision's reading and can be wrong, above all in numbers and
// tables: check every figure taken from it against the tiles.

import AppKit
import Foundation
import Vision

let args = CommandLine.arguments
guard args.count >= 3 else {
    FileHandle.standardError.write(Data("usage: swift read_screenshot.swift <image> <out-dir> [tile-height]\n".utf8))
    exit(2)
}
let imageURL = URL(fileURLWithPath: args[1])
let outDir = URL(fileURLWithPath: args[2])
let tileHeight = args.count > 3 ? Int(args[3]) ?? 1400 : 1400
let overlap = 120

guard let source = CGImageSourceCreateWithURL(imageURL as CFURL, nil),
      let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
    FileHandle.standardError.write(Data("cannot read \(imageURL.path)\n".utf8))
    exit(1)
}
try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

let width = image.width
let height = image.height

struct Line { let y: Int; let x: Int; let text: String }
var lines: [Line] = []
var tileLog = ""

func savePNG(_ cg: CGImage, scale: Double, to url: URL) throws {
    let w = Int(Double(cg.width) * scale), h = Int(Double(cg.height) * scale)
    let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpaceCreateDeviceRGB(),
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.interpolationQuality = .high
    ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
    let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
    try rep.representation(using: .png, properties: [:])!.write(to: url)
}

var top = 0
var index = 0
while top < height {
    let bottom = min(height, top + tileHeight + overlap)
    let rect = CGRect(x: 0, y: top, width: width, height: bottom - top)
    guard let tile = image.cropping(to: rect) else { break }

    let request = VNRecognizeTextRequest()
    request.recognitionLevel = .accurate
    request.usesLanguageCorrection = true
    request.recognitionLanguages = ["en-US", "zh-Hans"]
    try VNImageRequestHandler(cgImage: tile).perform([request])

    // A line belongs to this tile when its middle is in the part of the
    // tile no other tile owns, so the overlap is read once.
    let ownedFrom = index == 0 ? 0 : overlap / 2
    let ownedTo = bottom == height ? tile.height : tileHeight + overlap / 2
    for observation in request.results ?? [] {
        guard let best = observation.topCandidates(1).first else { continue }
        let box = observation.boundingBox  // normalised, origin bottom left
        let midY = Int((1 - box.midY) * Double(tile.height))
        guard midY >= ownedFrom, midY < ownedTo else { continue }
        lines.append(Line(y: top + Int((1 - box.maxY) * Double(tile.height)),
                          x: Int(box.minX * Double(width)),
                          text: best.string))
    }

    let name = String(format: "tile-%02d.png", index)
    try savePNG(tile, scale: 0.5, to: outDir.appendingPathComponent(name))
    tileLog += "\(name)\t\(top)\t\(bottom)\n"
    index += 1
    top += tileHeight
}

// Lines whose tops are within a few pixels are on one row: order them by x.
lines.sort { abs($0.y - $1.y) > 6 ? $0.y < $1.y : $0.x < $1.x }
let text = lines.map { String(format: "%6d %5d | %@", $0.y, $0.x, $0.text) }.joined(separator: "\n")
try (text + "\n").write(to: outDir.appendingPathComponent("text.txt"), atomically: true, encoding: .utf8)
try tileLog.write(to: outDir.appendingPathComponent("tiles.txt"), atomically: true, encoding: .utf8)
print("\(width)×\(height): \(lines.count) lines, \(index) tiles in \(outDir.path)")
