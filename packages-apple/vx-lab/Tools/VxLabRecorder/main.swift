// Companion CLI. Screen Recording permission belongs to the invoking terminal.
#if os(macOS) && DEBUG
import Foundation
import ScreenCaptureKit
import AVFoundation
import CoreMedia
import AppKit

let args = CommandLine.arguments


if args.count == 4, args[1] == "shot", let windowID = UInt32(args[2]) {
    let out = URL(fileURLWithPath: args[3])
    _ = NSApplication.shared
    Task { @MainActor in
        do {
            let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
            guard let window = content.windows.first(where: { $0.windowID == windowID }), let app = window.owningApplication,
                  let display = content.displays.first(where: { $0.frame.intersects(window.frame) }) else {
                FileHandle.standardError.write(Data("No window \(windowID)\n".utf8)); exit(1)
            }
            // Every on-screen window of the app (menus are their own windows), nothing else.
            let mine = content.windows.filter { $0.owningApplication?.processID == app.processID && $0.isOnScreen }
            let filter = SCContentFilter(display: display, including: mine)
            let config = SCStreamConfiguration()
            let scale = Int(filter.pointPixelScale)
            // The window, grown to take in menus that hang past its edges.
            let area = mine.reduce(window.frame) { $0.union($1.frame) }.intersection(display.frame)
            config.sourceRect = CGRect(x: area.minX - display.frame.minX, y: area.minY - display.frame.minY,
                                       width: area.width, height: area.height)
            config.width = Int(area.width) * scale
            config.height = Int(area.height) * scale
            config.showsCursor = false
            let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
            let rep = NSBitmapImageRep(cgImage: image)
            guard let data = rep.representation(using: .png, properties: [:]) else { throw CocoaError(.fileWriteUnknown) }
            try data.write(to: out, options: .atomic)
            print(out.path)
            exit(0)
        } catch {
            FileHandle.standardError.write(Data("\(error)\n".utf8)); exit(1)
        }
    }
    RunLoop.main.run()
}

guard args.count >= 4, let windowID = UInt32(args[1]), let seconds = Double(args[2]), seconds.isFinite, seconds > 0 else {
    FileHandle.standardError.write(Data("usage: vx-lab-record <windowID> <seconds> <out.mov> [fps]\n".utf8))
    exit(2)
}
let outURL = URL(fileURLWithPath: args[3])
guard let fps = Int32(args.count > 4 ? args[4] : "30"), (1...120).contains(fps) else {
    FileHandle.standardError.write(Data("Choose a frame rate from 1 to 120.\n".utf8))
    exit(2)
}

final class Recorder: NSObject, SCStreamOutput, @unchecked Sendable {
    let writer: AVAssetWriter
    let input: AVAssetWriterInput
    var started = false
    let queue = DispatchQueue(label: "vx-lab-record")

    init(url: URL, width: Int, height: Int) throws {
        guard !FileManager.default.fileExists(atPath: url.path) else { throw CocoaError(.fileWriteFileExists) }
        writer = try AVAssetWriter(outputURL: url, fileType: .mov)
        input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: width, AVVideoHeightKey: height,
            AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 12_000_000],
        ])
        input.expectsMediaDataInRealTime = true
        writer.add(input)
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sb: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .screen, sb.isValid,
              let attachments = CMSampleBufferGetSampleAttachmentsArray(sb, createIfNecessary: false) as? [[SCStreamFrameInfo: Any]],
              let raw = attachments.first?[.status] as? Int, SCFrameStatus(rawValue: raw) == .complete else { return }
        if !started {
            writer.startWriting()
            writer.startSession(atSourceTime: sb.presentationTimeStamp)
            started = true
        }
        if input.isReadyForMoreMediaData { input.append(sb) }
    }
}

_ = NSApplication.shared
Task { @MainActor in
    do {
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
        guard let window = content.windows.first(where: { $0.windowID == windowID }) else {
            FileHandle.standardError.write(Data("No window \(windowID)\n".utf8)); exit(1)
        }
        let filter = SCContentFilter(desktopIndependentWindow: window)
        let config = SCStreamConfiguration()
        let scale = Int(filter.pointPixelScale)
        config.width = Int(window.frame.width) * scale
        config.height = Int(window.frame.height) * scale
        config.minimumFrameInterval = CMTime(value: 1, timescale: fps)
        config.showsCursor = false
        config.ignoreShadowsSingleWindow = true
        let recorder = try Recorder(url: outURL, width: config.width, height: config.height)
        let stream = SCStream(filter: filter, configuration: config, delegate: nil)
        try stream.addStreamOutput(recorder, type: .screen, sampleHandlerQueue: recorder.queue)
        try await stream.startCapture()
        try await Task.sleep(for: .seconds(seconds))
        try await stream.stopCapture()
        recorder.queue.sync {}
        recorder.input.markAsFinished()
        await recorder.writer.finishWriting()
        print(outURL.path)
        exit(recorder.writer.status == .completed ? 0 : 1)
    } catch {
        FileHandle.standardError.write(Data("\(error)\n".utf8))
        exit(1)
    }
}
RunLoop.main.run()

#else
import Foundation
FileHandle.standardError.write(Data("The VxLab recorder requires a macOS Debug build.\n".utf8))
exit(1)
#endif
