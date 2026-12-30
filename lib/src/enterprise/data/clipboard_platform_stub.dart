import 'clipboard_payload.dart';

/// Web/stub implementation where native desktop clipboard inspection is unavailable.
Future<List<ClipboardPayload>> readWindowsNativeClipboardImpl() async =>
    const [];

/// Web/stub implementation where local filesystem path resolution is unavailable.
Future<List<ClipboardPayload>> parsePotentialFilePathsImpl(
  String input, {
  required String Function(String name) mimeFromExtension,
  required bool Function(String mime) isImageMime,
  required bool Function(String mime, String name) isTextFile,
}) async => const [];
