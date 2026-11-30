import 'package:adguard_logger/adguard_logger.dart';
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
  });

  group('Logger.log', () {
    test('records the caller of the log call', () async {
      final logger = Logger();
      final records = <LogRecord>[];
      logger.logStream.listen(records.add);

      _logFromFunction(logger, LogLevel.info);
      await pumpEventQueue();

      expect(records.single.trace.toString(), '_logFromFunction');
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
