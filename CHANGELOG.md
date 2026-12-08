## 1.0.4

* Added the `ignoredTypes` parameter to `LogTrace.current` to skip the frames
  of logger wrappers.
* Changed `LogTrace.current` to find the caller on the Dart VM without parsing
  the whole stack.
* Changed `LogTrace.current` to return `unknown` for stacks without symbols,
  for example in apps built with `--split-debug-info`.
* Changed `Logger.log` to skip records below `listenableLevel` before
  capturing the trace.
* Fixed `FileLogAppender` and `RotationFileController` throwing
  `UnsupportedError` on the web in apps compiled with dart2wasm.

## 1.0.2

* TODO: Describe initial release.

## 1.0.1

* TODO: Describe initial release.

## 0.0.1

* TODO: Describe initial release.
