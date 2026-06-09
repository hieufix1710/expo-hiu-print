package expo.modules.hiuprint

import expo.modules.kotlin.modules.Module
import expo.modules.kotlin.modules.ModuleDefinition

class ExpoHiuPrintModule : Module() {
  override fun definition() = ModuleDefinition {
    Name("ExpoHiuPrint")

    AsyncFunction("print") { job: Map<String, Any> ->
      val printers = job["printers"] as? List<Map<String, Any>> ?: throw Exception("Missing printers")
      val elements = job["elements"] as? List<Map<String, Any>> ?: throw Exception("Missing elements")

      printers.forEach { printer ->
        val host = printer["host"] as? String ?: throw Exception("Printer host is required")
        val port = (printer["port"] as? Number)?.toInt() ?: 9100
        val paperWidth = (printer["paperWidth"] as? Number)?.toInt() ?: 80

        val renderer = BitmapRenderer(if (paperWidth == 58) 384 else 576)
        val bitmap = renderer.render(elements)
        val escposData = BitmapToESCPOS.convert(bitmap)

        val hasCut = elements.any { it["type"] == "cut" }

        val networkPrinter = NetworkPrinter(host, port)
        networkPrinter.send(escposData, cut = hasCut)
      }
    }

    AsyncFunction("openCashBox") { job: Map<String, Any> ->
      val printers = job["printers"] as? List<Map<String, Any>> ?: throw Exception("Missing printers")

      printers.forEach { printer ->
        val host = printer["host"] as? String ?: throw Exception("Printer host is required")
        val port = (printer["port"] as? Number)?.toInt() ?: 9100
        NetworkPrinter(host, port).openCashBox()
      }
    }

    AsyncFunction("checkPrinterStatus") { printer: Map<String, Any> ->
      val host = printer["host"] as? String ?: return@AsyncFunction "disconnected"
      val port = (printer["port"] as? Number)?.toInt() ?: 9100
      val isConnected = NetworkPrinter(host, port).checkPrinterStatus()
      return@AsyncFunction if (isConnected) "connected" else "disconnected"
    }
  }
}
