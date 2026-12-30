import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'clipboard_payload.dart';

/// Inspects Windows native clipboard formats (Bitmap and FileDropList) via PowerShell.
Future<List<ClipboardPayload>> readWindowsNativeClipboardImpl() async {
  if (kIsWeb || !Platform.isWindows) return const [];

  const script = '''
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
if ([System.Windows.Forms.Clipboard]::ContainsImage()) {
    \$img = [System.Windows.Forms.Clipboard]::GetImage()
    \$ms = New-Object System.IO.MemoryStream
    \$img.Save(\$ms, [System.Drawing.Imaging.ImageFormat]::Png)
    Write-Output ("IMG:" + [Convert]::ToBase64String(\$ms.ToArray()))
} elseif ([System.Windows.Forms.Clipboard]::ContainsFileDropList()) {
    \$files = [System.Windows.Forms.Clipboard]::GetFileDropList()
    Write-Output ("FILES:" + [string]::Join("|", \$files))
} else {
    Write-Output "NONE"
}
''';

  final utf16leBytes = <int>[];
  for (final b in script.codeUnits) {
    utf16leBytes.add(b & 0xFF);
    utf16leBytes.add((b >> 8) & 0xFF);
  }
  final encodedCmd = base64.encode(utf16leBytes);

  final result = await Process.run('powershell', [
    '-NoProfile',
    '-NonInteractive',
    '-EncodedCommand',
    encodedCmd,
  ]);

  if (result.exitCode != 0) return const [];

  final output = result.stdout.toString().trim();

  // Native Image
  if (output.startsWith('IMG:')) {
    final b64 = output.substring(4).trim();
    if (b64.isNotEmpty) {
      final rawBytes = base64.decode(b64);
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      return [
        ClipboardPayload(
          type: ClipboardContentType.image,
          name: 'clipboard_screenshot_$timestamp.png',
          mimeType: 'image/png',
          bytes: rawBytes,
        ),
      ];
    }
  }

  // Native File Drop List
  if (output.startsWith('FILES:')) {
    final rawPaths = output.substring(6).trim();
    final paths = rawPaths.split('|').where((p) => p.trim().isNotEmpty);
    final payloads = <ClipboardPayload>[];

    for (final p in paths) {
      final file = File(p.trim());
      if (await file.exists()) {
        final name = p.trim().split(RegExp(r'[/\\]')).last;
        final mime = _mimeFromExtensionFallback(name);
        final bytes = await file.readAsBytes();

        if (mime.toLowerCase().startsWith('image/')) {
          payloads.add(
            ClipboardPayload(
              type: ClipboardContentType.image,
              name: name,
              mimeType: mime,
              bytes: bytes,
              filePath: file.path,
            ),
          );
        } else {
          String? textContent;
          if (_isTextFileFallback(mime, name)) {
            try {
              textContent = await file.readAsString();
            } catch (_) {}
          }
          payloads.add(
            ClipboardPayload(
              type: ClipboardContentType.document,
              name: name,
              mimeType: mime,
              bytes: bytes,
              text: textContent,
              filePath: file.path,
            ),
          );
        }
      }
    }

    if (payloads.isNotEmpty) return payloads;
  }

  return const [];
}

/// Resolves pasted filesystem paths to [ClipboardPayload] entries on native platforms.
Future<List<ClipboardPayload>> parsePotentialFilePathsImpl(
  String input, {
  required String Function(String name) mimeFromExtension,
  required bool Function(String mime) isImageMime,
  required bool Function(String mime, String name) isTextFile,
}) async {
  if (kIsWeb) return const [];

  final lines = input
      .split('\n')
      .map(
        (l) => l.trim().replaceAll(
          RegExp(
            r'^["'
            "'"
            r']|["'
            "'"
            r']$',
          ),
          '',
        ),
      )
      .where((l) => l.isNotEmpty);

  final payloads = <ClipboardPayload>[];

  for (var path in lines) {
    if (path.startsWith('file:///') || path.startsWith('file://')) {
      path = Uri.parse(path).toFilePath();
    }

    final file = File(path);
    if (await file.exists()) {
      final name = path.split(RegExp(r'[/\\]')).last;
      final mime = mimeFromExtension(name);
      final bytes = await file.readAsBytes();

      if (isImageMime(mime)) {
        payloads.add(
          ClipboardPayload(
            type: ClipboardContentType.image,
            name: name,
            mimeType: mime,
            bytes: bytes,
            filePath: file.path,
          ),
        );
      } else {
        String? textContent;
        if (isTextFile(mime, name)) {
          try {
            textContent = await file.readAsString();
          } catch (_) {}
        }
        payloads.add(
          ClipboardPayload(
            type: ClipboardContentType.document,
            name: name,
            mimeType: mime,
            bytes: bytes,
            text: textContent,
            filePath: file.path,
          ),
        );
      }
    }
  }

  return payloads;
}

String _mimeFromExtensionFallback(String name) {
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

bool _isTextFileFallback(String mimeType, String filename) {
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
