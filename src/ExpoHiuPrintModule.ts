import { requireNativeModule } from "expo";
import type { ExpoHiuPrintModuleType } from "./types";

const ExpoHiuPrintModule =
  requireNativeModule<ExpoHiuPrintModuleType>("ExpoHiuPrint");

export default ExpoHiuPrintModule;
