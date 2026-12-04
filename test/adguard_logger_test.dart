import 'package:adguard_logger/adguard_logger.dart';
import 'package:adguard_logger/src/util/platform_path_util.dart';
import 'package:test/test.dart';

String _traceFromFunction() => LogTrace.current().toString();

String _detailedTraceFromFunction() => LogTrace.current(detailed: true).toString();

String _traceThroughWrapper() => _LoggerWrapper().trace();

void _logFromFunction(Logger logger, LogLevel level) => logger.log('message', level: level);

class _Caller {
  String trace() => LogTrace.current().toString();
}

class _LoggerWrapper {
  String trace() => LogTrace.current(ignoredTypes: const ['_LoggerWrapper']).toString();
}

void main() {
  // The caller names are checked on the VM only, the stack format of the web differs.
  group('LogTrace.current', () {
    test('returns the calling function', () {
      expect(_traceFromFunction(), '_traceFromFunction');
    });

    test('returns the calling method with its class', () {
      expect(_Caller().trace(), '_Caller.trace');
    });

    test('replaces anonymous closures with <fn>', () {
      expect(LogTrace.current().toString(), 'main.<fn>.<fn>');
    });

    test('skips frames of ignored types', () {
      expect(_traceThroughWrapper(), '_traceThroughWrapper');
    });

    test('adds the location in the detailed mode', () {
      expect(
        _detailedTraceFromFunction(),
        matches(RegExp(r'^_detailedTraceFromFunction \S*adguard_logger_test\.dart \d+:\d+$')),
      );
    });
  }, testOn: 'vm');

  // On the web the stack is parsed with `Trace`. The VM fast path would return unknown there.
  group('LogTrace.current on the web', () {
    test('parses the stack with Trace instead of returning unknown', () {
      final trace = LogTrace.current().toString();

      expect(trace, isNot('unknown'));
      expect(trace, isNotEmpty);
    });
  }, testOn: 'browser');

  // `Platform.pathSeparator` is not supported on the web, dart2wasm throws on access.
  group('PlatformPathUtil on the web', () {
    test('returns the slash without touching Platform', () {
      expect(PlatformPathUtil.platformSeparator, '/');
    });
  }, testOn: 'browser');

  group('LogTrace.findVmCallerMember', () {
    test('returns unknown for a stack without symbolized frames', () {
      const stackTrace = '''
*** *** *** *** *** *** *** *** *** *** *** *** *** *** *** ***
pid: 92771, tid: 6161117184, name DartWorker
os: macos arch: arm64 comp: no sim: no
build_id: 'ce8da3bff6dbee3f464aed71edb3d1e1'
isolate_dso_base: 103210000, vm_dso_base: 103210000
isolate_instructions: 103220000, vm_instructions: 103214000
    #00 abs 000000010325c4db virt 000000000004c4db _kDartIsolateSnapshotInstructions+0x3c4db
    #01 abs 000000010326167f virt 000000000005167f _kDartIsolateSnapshotInstructions+0x4167f''';

      expect(LogTrace.findVmCallerMember(stackTrace, const []), 'unknown');
    });

    test('returns unknown for an empty stack', () {
      expect(LogTrace.findVmCallerMember('', const []), 'unknown');
    });

    test('returns null if all the frames belong to the logger', () {
      const stackTrace = '''
#0      new LogTrace.current (package:adguard_logger/src/model/log_trace.dart:30:15)
#1      Logger.log (package:adguard_logger/src/logger.dart:217:14)''';

      expect(LogTrace.findVmCallerMember(stackTrace, const []), isNull);
    });

    test('returns the first frame outside the logger', () {
      const stackTrace = '''
#0      new LogTrace.current (package:adguard_logger/src/model/log_trace.dart:30:15)
#1      Logger.log (package:adguard_logger/src/logger.dart:217:14)
#2      Foo.load.<load_async_body> (package:app/foo.dart:10:5)
#3      main (package:app/main.dart:3:3)''';

      expect(LogTrace.findVmCallerMember(stackTrace, const []), 'Foo.load.<async>');
    });
  });

  group('Logger.log', () {
    test('records the caller of the log call', () async {
      final logger = Logger();
      final records = <LogRecord>[];
      logger.logStream.listen(records.add);

      _logFromFunction(logger, LogLevel.info);
      await pumpEventQueue();

      expect(records.single.trace.toString(), '_logFromFunction');
    }, testOn: 'vm');

    test('delivers records at the listenable level', () async {
      final logger = Logger(listenableLevel: LogLevel.info);
      final records = <LogRecord>[];
      logger.logStream.listen(records.add);

      _logFromFunction(logger, LogLevel.info);
      await pumpEventQueue();

      expect(records, hasLength(1));
    });

    test('skips records below the listenable level', () async {
      final logger = Logger(listenableLevel: LogLevel.info);
      final records = <LogRecord>[];
      logger.logStream.listen(records.add);

      _logFromFunction(logger, LogLevel.debug);
      await pumpEventQueue();

      expect(records, isEmpty);
    });
  });
}
