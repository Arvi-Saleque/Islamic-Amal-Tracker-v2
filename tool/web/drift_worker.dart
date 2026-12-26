// Source of web/drift_worker.js, the worker the browser build's database runs
// in (see lib/src/core/database/connection/connection_web.dart). Rebuild it
// after a drift upgrade:
//   dart compile js -O4 -o web/drift_worker.js tool/web/drift_worker.dart
import 'package:drift/wasm.dart';

void main() => WasmDatabase.workerMainForOpen();
