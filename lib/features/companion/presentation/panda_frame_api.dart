import 'dart:convert';

/// Sends one message to the panda page.
typedef PandaSend = void Function(Map<String, Object?> message);

/// Reads a message from the panda page. Anything else gives null.
Map<String, dynamic>? readPandaMessage(Object? raw) {
  if (raw is! String || raw.length > 2000) return null;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic> && decoded['panda'] == 1) {
      return decoded;
    }
  } catch (_) {}
  return null;
}
