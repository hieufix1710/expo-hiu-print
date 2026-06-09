import type { ProxyNativeModule } from "expo-modules-core";

export interface Printer {
  name: string;
  host: string;
  port: number;
  paperWidth: number;
}

export interface PrintElement {
  type: "text" | "line" | "table" | "qr" | "feed" | "cut";
  value?: string;
  align?: "left" | "center" | "right";
  bold?: boolean;
  size?: "small" | "normal" | "large";
  headers?: {
    text: string;
    align?: "left" | "center" | "right";
    bold?: boolean;
  }[];
  rows?: {
    text: string;
    align?: "left" | "center" | "right";
    bold?: boolean;
  }[][];
  data?: string;
  lines?: number;
  widthPercent?: number;
}

export interface PrintJob {
  printers: Printer[];
  elements: PrintElement[];
}

export interface ExpoHiuPrintModuleType extends ProxyNativeModule {
  print(job: PrintJob): Promise<void>;
  openCashBox(job: { printers: Printer[] }): Promise<void>;
  checkPrinterStatus(printer: Printer): Promise<"connected" | "disconnected">;
}
