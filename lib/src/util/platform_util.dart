/// Utility class for checking the platform the code is compiled for.
abstract class PlatformUtil {
  /// Whether the code is compiled for the web, with dart2js or dart2wasm.
  ///
  /// Both web compilers define `dart.library.js_interop`, dart2wasm does not define `dart.library.js_util`.
  static const bool isWeb = bool.fromEnvironment('dart.library.js_interop');
}
