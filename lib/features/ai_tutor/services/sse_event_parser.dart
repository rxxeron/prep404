import 'dart:convert';

/// Incremental parser for `text/event-stream` bodies whose events carry a JSON
/// object on their `data:` line(s), as emitted by the Prep404 AI service
/// (`/api/v1/ai/doubt-solver`, `/api/v1/ai/chat/sessions/:id/messages`).
///
/// Feed raw decoded chunks with [add]; complete events are returned as soon as
/// their blank-line terminator arrives. Call [close] at end of stream to flush
/// a final event that was not followed by a blank line.
class SseJsonEventParser {
  String _buffer = '';

  List<Map<String, dynamic>> add(String chunk) {
    _buffer += chunk.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final parts = _buffer.split('\n\n');
    _buffer = parts.removeLast();
    return _parseBlocks(parts);
  }

  List<Map<String, dynamic>> close() {
    final rest = _buffer;
    _buffer = '';
    if (rest.trim().isEmpty) return const [];
    return _parseBlocks([rest]);
  }

  static List<Map<String, dynamic>> _parseBlocks(List<String> blocks) {
    final events = <Map<String, dynamic>>[];
    for (final block in blocks) {
      final dataLines = <String>[];
      for (final line in block.split('\n')) {
        if (!line.startsWith('data:')) continue; // ignores comments / event: / id:
        var value = line.substring(5);
        if (value.startsWith(' ')) value = value.substring(1);
        dataLines.add(value);
      }
      if (dataLines.isEmpty) continue;
      final payload = dataLines.join('\n').trim();
      if (payload.isEmpty) continue;
      try {
        final decoded = jsonDecode(payload);
        if (decoded is Map) events.add(Map<String, dynamic>.from(decoded));
      } catch (_) {
        // Malformed event: skip it rather than abort the whole stream.
      }
    }
    return events;
  }
}
