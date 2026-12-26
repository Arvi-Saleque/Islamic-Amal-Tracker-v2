// Opens the app's database file. The phone (Android / iOS) keeps the
// SQLite file it always had; the browser build (Flutter web) runs SQLite as
// WebAssembly and keeps the data in the browser's own storage.
export 'connection_native.dart'
    if (dart.library.js_interop) 'connection_web.dart';
