//
//  ProtectionOverrideIconLog.swift
//  BeverageDirector
//

import Foundation
import os

/// Follows the unified log for `ProtectionOverrideIconEvent`s and starts over when `log stream` ends.
/// It needs no permission, but macOS only lets administrators read the log.
enum ProtectionOverrideIconLog {
    static func events() -> AsyncStream<ProtectionOverrideIconEvent> {
        AsyncStream { continuation in
            let task = Task {
                while !Task.isCancelled {
                    for await event in stream() {
                        continuation.yield(event)
                    }
                    guard !Task.isCancelled else { break }
                    continuation.yield(.detached)
                    Logger.liveActivities.error("log stream ended, starting it again")
                    try? await Task.sleep(for: .seconds(5))
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    /// The events of one `log` process, which is stopped when nobody listens anymore.
    private static func stream() -> AsyncStream<ProtectionOverrideIconEvent> {
        AsyncStream { continuation in
            let process = Process()
            process.executableURL = URL(filePath: "/usr/bin/log")
            process.arguments = ["stream", "--style", "compact", "--level", "default", "--predicate", ProtectionOverrideIconEvent.predicate]
            // The icon is drawn about a quarter of a second after it's created, often while the Mac is busy waking up.
            process.qualityOfService = .userInteractive
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = FileHandle.nullDevice

            let output = pipe.fileHandleForReading
            let queue = DispatchQueue(label: "net.dog-cow.BeverageDirector.ProtectionOverrideIconLog", qos: .userInteractive)
            let source = DispatchSource.makeReadSource(fileDescriptor: output.fileDescriptor, queue: queue)
            let buffer = OSAllocatedUnfairLock(initialState: Data())
            source.setEventHandler { @Sendable in
                let data = output.availableData
                guard !data.isEmpty else {
                    continuation.finish()
                    return
                }
                let lines = buffer.withLock { buffer in
                    buffer.append(data)
                    guard let end = buffer.lastIndex(of: UInt8(ascii: "\n")) else { return [String]() }
                    let complete = String(decoding: buffer[..<end], as: UTF8.self)
                    buffer = Data(buffer[(end + 1)...])
                    return complete.split(separator: "\n").map(String.init)
                }
                for line in lines {
                    if let event = ProtectionOverrideIconEvent(line: line) { continuation.yield(event) }
                }
            }
            source.setCancelHandler { @Sendable in try? output.close() }
            continuation.onTermination = { @Sendable _ in
                source.cancel()
                if process.isRunning { process.terminate() }
            }
            source.activate()
            do {
                try process.run()
            } catch {
                Logger.liveActivities.error("Starting log stream failed: \(String(describing: error), privacy: .public)")
                continuation.finish()
            }
        }
    }
}
