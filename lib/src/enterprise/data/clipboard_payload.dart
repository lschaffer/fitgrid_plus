import 'dart:typed_data';

/// The recognized category of content extracted from the system clipboard.
enum ClipboardContentType {
  /// Image content (PNG, JPEG, GIF, WebP, or native screenshot bitmap).
  image,

  /// Document content (CSV, TSV, JSON, Markdown, PDF, Office, or plain file).
  document,

  /// Plain text content copied to the clipboard.
  text,
}

/// A structured representation of data extracted from the system clipboard.
class ClipboardPayload {
  /// The recognized category of this clipboard payload.
  final ClipboardContentType type;

  /// Suggested filename for this clipboard item.
  final String name;

  /// MIME type describing the payload content.
  final String mimeType;

  /// Raw binary contents when available (images or file attachments).
  final Uint8List? bytes;

  /// Decoded text contents when the payload represents text or a text file.
  final String? text;

  /// Original filesystem path on native platforms, or `null` on web/in-memory items.
  final String? filePath;

  /// Creates a [ClipboardPayload] describing a clipboard item.
  const ClipboardPayload({
    required this.type,
    required this.name,
    required this.mimeType,
    this.bytes,
    this.text,
    this.filePath,
  });

  /// True if this payload represents media (image or document) rather than plain text.
  bool get isMedia =>
      type == ClipboardContentType.image ||
      type == ClipboardContentType.document;
}
