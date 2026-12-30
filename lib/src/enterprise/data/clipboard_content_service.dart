import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'clipboard_payload.dart';
import 'clipboard_platform_stub.dart'
    if (dart.library.io) 'clipboard_platform_io.dart';

export 'clipboard_payload.dart';

/// Unified service for extracting images, documents, and rich content from
/// the system clipboard across desktop (Windows/macOS/Linux), mobile, and web.
class ClipboardContentService {
  /// Private constructor; all members are static.
  const ClipboardContentService._();

  /// Reads the current system clipboard and identifies if it holds:
  /// 1. A native bitmap image (Windows clipboard CF_BITMAP/PNG)
  /// 2. Native file drop list (files copied in Explorer)
  /// 3. A file path pointing to an existing file (image or document)
  /// 4. A base64 data URI (`data:image/...;base64,...`)
  /// 5. Normal text
  static Future<List<ClipboardPayload>> readClipboard() async {
    // 1. On native Windows desktop, check for native clipboard image or file drop list
    if (!kIsWeb) {
      try {
        final nativePayloads = await readWindowsNativeClipboardImpl();
        if (nativePayloads.isNotEmpty) {
          return nativePayloads;
        }
      } catch (e) {
        debugPrint('[ClipboardContentService] Windows native check failed: $e');
      }
    }

    // 2. Check standard text clipboard for Base64 Data URIs, file paths, or text
    try {
      final textData = await Clipboard.getData(Clipboard.kTextPlain);
      if (textData?.text != null && textData!.text!.trim().isNotEmpty) {
        final raw = textData.text!.trim();

        // 2a. Base64 Data URI (e.g. data:image/png;base64,iVBOR...)
        if (raw.startsWith('data:image/')) {
          final uriPayload = await _parseDataUri(raw);
          if (uriPayload != null) return [uriPayload];
        }

        // 2b. Check if raw text represents existing file paths on disk
        if (!kIsWeb) {
          final filePayloads = await parsePotentialFilePathsImpl(
            raw,
            mimeFromExtension: _mimeFromExtension,
            isImageMime: _isImageMime,
            isTextFile: _isTextFile,
          );
          if (filePayloads.isNotEmpty) return filePayloads;
        }

        // 2c. Normal text fallback
        return [
          ClipboardPayload(
            type: ClipboardContentType.text,
            name: 'text',
            mimeType: 'text/plain',
            text: raw,
          ),
        ];
      }
    } catch (e) {
      debugPrint('[ClipboardContentService] Text clipboard check failed: $e');
    }

    return const [];
  }

  static Future<ClipboardPayload?> _parseDataUri(String uri) async {
    try {
      final commaIdx = uri.indexOf(',');
      if (commaIdx == -1) return null;

      final header = uri.substring(0, commaIdx);
      final dataStr = uri.substring(commaIdx + 1);

      var mime = 'image/png';
      final mimeMatch = RegExp(r'data:([^;]+);').firstMatch(header);
      if (mimeMatch != null) {
        mime = mimeMatch.group(1) ?? 'image/png';
      }

      final rawBytes = base64.decode(dataStr);

      return ClipboardPayload(
        type: ClipboardContentType.image,
        name: 'clipboard_image_${DateTime.now().millisecondsSinceEpoch}.png',
        mimeType: mime,
        bytes: rawBytes,
      );
    } catch (_) {
      return null;
    }
  }

  static String _mimeFromExtension(String name) {
    final ext = name.split('.').last.toLowerCase();
    const map = <String, String>{
      'txt': 'text/plain',
      'md': 'text/markdown',
      'csv': 'text/csv',
      'tsv': 'text/tab-separated-values',
      'json': 'application/json',
      'xml': 'application/xml',
      'yaml': 'text/yaml',
      'yml': 'text/yaml',
      'html': 'text/html',
      'pdf': 'application/pdf',
      'doc': 'application/msword',
      'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'png': 'image/png',
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'gif': 'image/gif',
      'webp': 'image/webp',
    };
    return map[ext] ?? 'application/octet-stream';
  }

  static bool _isImageMime(String mime) =>
      mime.toLowerCase().startsWith('image/');

  static bool _isTextFile(String mimeType, String filename) {
    final mime = mimeType.toLowerCase();
    if (mime.startsWith('text/')) return true;
    final name = filename.toLowerCase();
    return name.endsWith('.txt') ||
        name.endsWith('.md') ||
        name.endsWith('.csv') ||
        name.endsWith('.tsv') ||
        name.endsWith('.json') ||
        name.endsWith('.yaml') ||
        name.endsWith('.yml') ||
        name.endsWith('.html');
  }
}
