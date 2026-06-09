import ExpoHiuPrintModule from "./ExpoHiuPrintModule";
import type { PrintJob, Printer } from "./types";

export function print(job: PrintJob): Promise<void> {
  return ExpoHiuPrintModule.print(job);
}

export function openCashBox(job: { printers: Printer[] }): Promise<void> {
  return ExpoHiuPrintModule.openCashBox(job);
}

export function checkPrinterStatus(
  printer: Printer,
): Promise<"connected" | "disconnected"> {
  return ExpoHiuPrintModule.checkPrinterStatus(printer);
}
