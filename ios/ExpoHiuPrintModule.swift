import ExpoModulesCore
import Network

public class ExpoHiuPrintModule: Module {
  public func definition() -> ModuleDefinition {
    Name("ExpoHiuPrint")

    AsyncFunction("print") { (job: [String: Any]) in
      guard let printers = job["printers"] as? [[String: Any]], let elements = job["elements"] as? [[String: Any]] else {
        throw NSError(domain: "ExpoHiuPrint", code: 400, userInfo: [NSLocalizedDescriptionKey: "Invalid arguments"])
      }

      for printer in printers {
        let host = printer["host"] as? String ?? ""
        let port = printer["port"] as? Int ?? 9100
        let printerWidth = printer["paperWidth"] as? Int ?? 576

        let paperWidthPx = (printerWidth == 58) ? 384 : 576

        let renderer = BitmapRenderer(paperWidthPx: paperWidthPx)

        guard let image = renderer.render(elements: elements) else {
           throw NSError(domain: "ExpoHiuPrint", code: 500, userInfo: [NSLocalizedDescriptionKey: "Failed to render image"])
        }

        guard let escposData = BitmapToESCPOS.convert(image) else {
           throw NSError(domain: "ExpoHiuPrint", code: 500, userInfo: [NSLocalizedDescriptionKey: "Failed to convert to ESC/POS"])
        }

        let hasCut = elements.contains { ($0["type"] as? String) == "cut" }
        let networkPrinter = NetworkPrinter(host: host, port: port)
        try networkPrinter.send(data: escposData, cut: hasCut)
      }
    }

    AsyncFunction("openCashBox") { (job: [String: Any]) in
      guard let printers = job["printers"] as? [[String: Any]] else { return }
      for printer in printers {
        let host = printer["host"] as? String ?? ""
        let port = printer["port"] as? Int ?? 9100
        try NetworkPrinter(host: host, port: port).openCashBox()
      }
    }

    AsyncFunction("checkPrinterStatus") { (printer: [String: Any]) async -> String in
      let host = printer["host"] as? String ?? ""
      let port = printer["port"] as? Int ?? 9100

      guard let portValue = NWEndpoint.Port(rawValue: UInt16(port)) else {
        return "disconnected"
      }
      let connection = NWConnection(host: NWEndpoint.Host(host), port: portValue, using: .tcp)

      return await withCheckedContinuation { continuation in
        var didResume = false
        connection.stateUpdateHandler = { state in
          guard !didResume else { return }
          switch state {
          case .ready:
            didResume = true
            connection.cancel()
            continuation.resume(returning: "connected")
          case .failed, .waiting:
            didResume = true
            connection.cancel()
            continuation.resume(returning: "disconnected")
          default:
            break
          }
        }
        connection.start(queue: .global())

        DispatchQueue.global().asyncAfter(deadline: .now() + 3) {
          guard !didResume else { return }
          didResume = true
          connection.cancel()
          continuation.resume(returning: "disconnected")
        }
      }
    }
  }
}
