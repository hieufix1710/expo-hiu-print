import Foundation

class NetworkPrinter {
    let host: String
    let port: Int

    init(host: String, port: Int) {
        self.host = host
        self.port = port
    }

    func send(data: Data, cut: Bool = false) throws {
        var readStream: Unmanaged<CFReadStream>?
        var writeStream: Unmanaged<CFWriteStream>?
        CFStreamCreatePairWithSocketToHost(kCFAllocatorDefault, host as CFString, UInt32(port), &readStream, &writeStream)

        guard let out = writeStream?.takeRetainedValue() else {
            throw NSError(domain: "NetworkPrinter", code: 1, userInfo: [NSLocalizedDescriptionKey: "Cannot open output stream"])
        }
        CFWriteStreamOpen(out)
        defer { CFWriteStreamClose(out) }

        var bytes = [UInt8](data)
        let written = CFWriteStreamWrite(out, &bytes, bytes.count)
        guard written == bytes.count else {
            throw NSError(domain: "NetworkPrinter", code: 2, userInfo: [NSLocalizedDescriptionKey: "Wrote \(written) of \(bytes.count) bytes"])
        }

        if cut {
            var cutCmd: [UInt8] = [0x1B, 0x64, 0x03, 0x1D, 0x56, 0x00]
            CFWriteStreamWrite(out, &cutCmd, cutCmd.count)
        }
    }

    func openCashBox() throws {
        var readStream: Unmanaged<CFReadStream>?
        var writeStream: Unmanaged<CFWriteStream>?
        CFStreamCreatePairWithSocketToHost(kCFAllocatorDefault, host as CFString, UInt32(port), &readStream, &writeStream)

        guard let out = writeStream?.takeRetainedValue() else {
            throw NSError(domain: "NetworkPrinter", code: 1, userInfo: [NSLocalizedDescriptionKey: "Cannot open output stream"])
        }
        CFWriteStreamOpen(out)
        defer { CFWriteStreamClose(out) }

        var cmd: [UInt8] = [0x10, 0x14, 0x01, 0x00, 0x00]
        CFWriteStreamWrite(out, &cmd, cmd.count)
    }
}
