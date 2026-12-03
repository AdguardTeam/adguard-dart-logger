import 'package:meta/meta.dart';
import 'package:stack_trace/stack_trace.dart';

/// Represents a log trace, capturing stack trace information.
///
/// This class is used to obtain and store information about the current execution stack,
/// filtering out frames from the `adguard_logger` package by default.
class LogTrace {

  static const _packageName = 'adguard_logger';

  static const _unknownCaller = 'unknown';

  /// Both dart2js and dart2wasm define `dart.library.js_interop`, `dart.library.js_util` is not defined in dart2wasm.
  static bool get _kIsWeb => const bool.fromEnvironment('dart.library.js_interop');

  /// Matches a Dart VM stack frame, the same way as [Frame.parseVM].
  static final _vmFrameRegex = RegExp(r'^#\d+\s+(\S.*) \((.+?)((?::\d+){0,2})\)$');

  /// Matches an async body member name, which [Frame.parseVM] replaces with `<async>`.
  static final _asyncBodyRegex = RegExp(r'<(<anonymous closure>|[^>]+)_async_body>');

  /// The string representation of the trace.
  final String _trace;

  /// Creates a [LogTrace] with a specified trace string.
  const LogTrace(String trace) : _trace = trace;

  /// Captures the current stack trace.
  ///
  /// If [detailed] is set to true, the full location information will be included.
  /// Otherwise, only the member name of the first relevant stack frame is recorded.
  ///
  /// Frames of the members of [ignoredTypes] are skipped too, so a logger wrapper
  /// can pass its own class name to point the trace at the real call site.
  LogTrace.current({bool detailed = false, Iterable<String> ignoredTypes = const []})
      : _trace = _parseStackTrace(
          StackTrace.current,
          detailed,
          ignoredTypes,
        );

  /// Parses the current stack trace, filtering out frames from the 'adguard_logger' package.
  ///
  /// If [detailed] is true, includes location details from the stack trace.
  /// Otherwise, only the member name is returned.
  ///
  /// On the Dart VM the member name is found without parsing the whole stack.
  /// On the web and in the detailed mode the whole stack is parsed with [Trace].
  static String _parseStackTrace(StackTrace trace, bool detailed, Iterable<String> ignoredTypes) {
    if (!detailed && !_kIsWeb) {
      final member = findVmCallerMember(trace.toString(), ignoredTypes);
      if (member != null) {
        return member;
      }
    }

    return _parseFullStackTrace(detailed, ignoredTypes);
  }

  /// Returns the member name of the first relevant frame of a Dart VM [stackTrace].
  ///
  /// Reads the stack line by line and stops at the first relevant frame.
  ///
  /// Returns `unknown` if the stack has no symbolized frames. This is the case of an app built
  /// with `--split-debug-info`: the frames have no member names, so the caller cannot be restored.
  /// Returns `null` if all the frames are skipped, then the whole stack can be parsed with [Trace].
  @visibleForTesting
  static String? findVmCallerMember(String stackTrace, Iterable<String> ignoredTypes) {
    var hasFrames = false;
    var start = 0;
    while (start < stackTrace.length) {
      final newline = stackTrace.indexOf('\n', start);
      final end = newline < 0 ? stackTrace.length : newline;
      final match = _vmFrameRegex.firstMatch(stackTrace.substring(start, end).trimRight());
      start = end + 1;
      if (match == null) {
        continue;
      }

      hasFrames = true;
      final member = match[1]!;
      if (_isLoggerLocation(match[2]!) || _isIgnoredMember(member, ignoredTypes)) {
        continue;
      }

      return member.replaceAll(_asyncBodyRegex, '<async>').replaceAll('<anonymous closure>', '<fn>');
    }

    return hasFrames ? null : _unknownCaller;
  }

  static String _parseFullStackTrace(bool detailed, Iterable<String> ignoredTypes) {
    final frames = Trace.current().frames;
    final frame = frames.firstWhere(
      (frame) => _checkNotLoggerTrace(frame) && !_isIgnoredMember(frame.member, ignoredTypes),
      orElse: () => frames.first,
    );
    var traceToReturn = frame.member ?? '';

    if (detailed || traceToReturn.isEmpty) {
      traceToReturn += ' ${frame.location}';
    }
    return traceToReturn.trim();
  }

  static bool _checkNotLoggerTrace(Frame frame) =>
      frame.package == null ? !frame.library.contains('/$_packageName/') : frame.package != _packageName;

  static bool _isLoggerLocation(String location) => location.startsWith('package:')
      ? location.startsWith('package:$_packageName/')
      : location.contains('/$_packageName/');

  static bool _isIgnoredMember(String? member, Iterable<String> ignoredTypes) =>
      member != null && ignoredTypes.any((type) => member.startsWith('$type.'));

  @override
  String toString() => _trace;
}
