// Conditional entry point: web implementation flips on clean (path) URLs;
// every other platform gets the no-op. `dart.library.js_interop` is true on
// both JS and Wasm web builds and false on mobile/desktop.
export 'url_strategy_noop.dart' if (dart.library.js_interop) 'url_strategy_web.dart';
