# expo-hiu-print

Network thermal printer module for Expo — supports ESC/POS printers over TCP/IP on iOS and Android. Built for Waitee POS.

## Features

- Print **text**, **lines**, **tables**, **QR codes**, paper **feed**, and auto **cut**
- **Open cash drawer** via ESC/POS command
- **Check printer status** (connected / disconnected)
- Supports **58mm** and **80mm** paper widths
- Bitmap rendering → ESC/POS raster conversion for consistent output across platforms
- Native implementations in **Swift** (iOS) and **Kotlin** (Android)
- No external printer SDKs required — pure TCP socket communication

## Installation

```bash
npx expo install expo-hiu-print
```

## API

```ts
import {
  print,
  openCashBox,
  checkPrinterStatus,
} from "expo-hiu-print";
```

### `print(job: PrintJob): Promise<void>`

Send a print job to one or more network printers.

```ts
await print({
  printers: [
    { name: "Kitchen", host: "192.168.1.100", port: 9100, paperWidth: 80 },
  ],
  elements: [
    { type: "text", value: "Receipt #1234", align: "center", bold: true, size: "large" },
    { type: "line" },
    { type: "table", headers: [
        { text: "Item", align: "left", bold: true },
        { text: "Qty", align: "center", bold: true },
        { text: "Price", align: "right", bold: true },
      ], rows: [
        [{ text: "Coffee" }, { text: "2", align: "center" }, { text: "$5.00", align: "right" }],
        [{ text: "Croissant" }, { text: "1", align: "center" }, { text: "$3.50", align: "right" }],
      ] },
    { type: "line" },
    { type: "text", value: "Total: $8.50", align: "right", bold: true },
    { type: "feed", lines: 3 },
    { type: "qr", data: "https://example.com/receipt/1234" },
    { type: "cut" },
  ],
});
```

### `openCashBox(job: { printers: Printer[] }): Promise<void>`

Trigger the cash drawer on all specified printers.

```ts
await openCashBox({
  printers: [{ host: "192.168.1.100", port: 9100, paperWidth: 80 }],
});
```

### `checkPrinterStatus(printer: Printer): Promise<"connected" | "disconnected">`

Test whether a printer is reachable over TCP.

```ts
const status = await checkPrinterStatus({
  host: "192.168.1.100",
  port: 9100,
  paperWidth: 80,
});

if (status === "connected") {
  // printer is online
}
```

## Types

### `Printer`

| Field        | Type     | Description                          |
| ------------ | -------- | ------------------------------------ |
| `name`       | `string` | Display name                         |
| `host`       | `string` | IP address or hostname               |
| `port`       | `number` | TCP port (default: `9100`)           |
| `paperWidth` | `number` | Paper width in mm — `58` or `80`     |

### `PrintElement`

| Field          | Type                                           | Description                      |
| -------------- | ---------------------------------------------- | -------------------------------- |
| `type`         | `"text" \| "line" \| "table" \| "qr" \| "feed" \| "cut"` | Element type                     |
| `value`        | `string`                                       | Text content (for `text` type)   |
| `align`        | `"left" \| "center" \| "right"`                | Text alignment                   |
| `bold`         | `boolean`                                      | Bold text                        |
| `size`         | `"small" \| "normal" \| "large"`               | Font size                        |
| `headers`      | `{ text, align?, bold? }[]`                    | Table column headers             |
| `rows`         | `{ text, align?, bold? }[][]`                  | Table row data                   |
| `data`         | `string`                                       | QR code data (for `qr` type)     |
| `lines`        | `number`                                       | Number of line feeds (for `feed`)|
| `widthPercent` | `number`                                       | Table width as fraction (0–1)    |

### `PrintJob`

| Field      | Type              | Description                         |
| ---------- | ----------------- | ----------------------------------- |
| `printers` | `Printer[]`       | Array of target printers            |
| `elements` | `PrintElement[]`  | Print content elements              |

## How It Works

1. **Render** — Print elements are drawn to an offscreen bitmap (384px or 576px wide depending on paper size)
2. **Convert** — The bitmap is converted to ESC/POS raster format (`GS v 0`)
3. **Transmit** — Raw ESC/POS bytes are sent over a TCP socket to the printer

## Peer Dependencies

- `expo`
- `react`
- `react-native`

## License

MIT
