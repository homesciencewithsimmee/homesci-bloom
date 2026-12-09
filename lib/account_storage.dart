import 'dart:convert';

/// Scope data to the stable Google account ID, never a typed email address.
String accountStoragePrefix(String accountId) {
  if (accountId.trim().isEmpty) throw ArgumentError('Missing account ID');
  return 'simmee_account_v2:${Uri.encodeComponent(accountId)}:';
}

String accountStorageKey(String accountId, String key) =>
    '${accountStoragePrefix(accountId)}$key';

/// Recover valid rows without crashing on corrupted preferences.
List<T> decodeAccountRows<T>(
    String? raw, T Function(Map<String, dynamic>) decode) {
  if (raw == null || raw.isEmpty) return [];
  try {
    final rows = jsonDecode(raw);
    if (rows is! List) return [];
    final result = <T>[];
    for (final row in rows) {
      if (row is! Map) continue;
      try {
        result.add(decode(Map<String, dynamic>.from(row)));
      } catch (_) {
        // Skip only the invalid row.
      }
    }
    return result;
  } catch (_) {
    return [];
  }
}
