// Host-side text recognition for native-test screenshots of a test VM.
//
//   screen_ocr <image.png>
//
// Prints one JSON array of {"text", "x", "y", "width", "height", "confidence"} with
// pixel coordinates from the image's top-left corner. Uses the Vision framework, so it
// runs on the operator's Mac and never inside the VM under test.
import CoreGraphics
import Foundation
import ImageIO
import Vision

guard CommandLine.arguments.count == 2 else {
    FileHandle.standardError.write("usage: screen_ocr <image.png>\n".data(using: .utf8)!)
    exit(2)
}
let url = URL(fileURLWithPath: CommandLine.arguments[1])
guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
      let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
else {
    FileHandle.standardError.write("cannot read image\n".data(using: .utf8)!)
    exit(1)
}
let width = Double(image.width)
let height = Double(image.height)
let request = VNRecognizeTextRequest()
request.recognitionLevel = .accurate
request.usesLanguageCorrection = false
request.recognitionLanguages = ["en-US"]
request.minimumTextHeight = 0.004
let handler = VNImageRequestHandler(cgImage: image, options: [:])
do {
    try handler.perform([request])
} catch {
    FileHandle.standardError.write("recognition failed: \(error)\n".data(using: .utf8)!)
    exit(1)
}
var rows: [[String: Any]] = []
for observation in request.results ?? [] {
    guard let candidate = observation.topCandidates(1).first else { continue }
    let box = observation.boundingBox
    // Word boxes let callers click one link or button inside a recognized line.
    var words: [[String: Any]] = []
    let text = candidate.string
    var index = text.startIndex
    while index < text.endIndex {
        guard let start = text[index...].firstIndex(where: { !$0.isWhitespace }) else { break }
        let end = text[start...].firstIndex(where: { $0.isWhitespace }) ?? text.endIndex
        if let word = try? candidate.boundingBox(for: start..<end)?.boundingBox {
            words.append([
                "text": String(text[start..<end]),
                "x": Int((word.minX * width).rounded()),
                "y": Int(((1 - word.maxY) * height).rounded()),
                "width": Int((word.width * width).rounded()),
                "height": Int((word.height * height).rounded()),
            ])
        }
        index = end
    }
    rows.append([
        "words": words,
        "text": candidate.string,
        "x": Int((box.minX * width).rounded()),
        "y": Int(((1 - box.maxY) * height).rounded()),
        "width": Int((box.width * width).rounded()),
        "height": Int((box.height * height).rounded()),
        "confidence": Double(candidate.confidence),
    ])
}
let data = try JSONSerialization.data(withJSONObject: rows, options: [.sortedKeys])
FileHandle.standardOutput.write(data)
FileHandle.standardOutput.write("\n".data(using: .utf8)!)
