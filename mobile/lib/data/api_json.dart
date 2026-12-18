/// Small helpers to read backend JSON defensively. The backend is a Node /
/// Express / MongoDB API, so ids may be `id` or `_id`, keys may be camelCase
/// or snake_case, and a reply may be wrapped in `{ "data": ... }`.
library;

/// First non-empty value among [keys] as a String, else [fallback].
String pickStr(Map? j, List<String> keys, [String fallback = '']) {
  if (j == null) return fallback;
  for (final k in keys) {
    final v = j[k];
    if (v == null) continue;
    if (v is Map) {
      final inner = v['id'] ?? v['_id'];
      if (inner != null) return inner.toString();
      continue;
    }
    final s = v.toString();
    if (s.isNotEmpty) return s;
  }
  return fallback;
}

/// First value among [keys] that is a JSON object.
Map<String, dynamic>? pickMap(Map? j, List<String> keys) {
  if (j == null) return null;
  for (final k in keys) {
    final v = j[k];
    if (v is Map) return Map<String, dynamic>.from(v);
  }
  return null;
}

num? pickNum(Map? j, List<String> keys) {
  if (j == null) return null;
  for (final k in keys) {
    final v = j[k];
    if (v is num) return v;
    if (v is String) {
      final n = num.tryParse(v);
      if (n != null) return n;
    }
  }
  return null;
}

/// The record id: `id`, `_id`, or [extra] keys.
String pickId(Map? j, [List<String> extra = const []]) =>
    pickStr(j, [...extra, 'id', '_id']);

/// Unwraps `{ "data": {...} }` into the inner object.
Map<String, dynamic> unwrapObj(Object? body) {
  if (body is Map) {
    final data = body['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return Map<String, dynamic>.from(body);
  }
  throw const FormatException('expected a JSON object');
}

/// Unwraps a list that is either the body itself or under a common key.
List unwrapList(Object? body) {
  if (body is List) return body;
  if (body is Map) {
    for (final k in ['data', 'items', 'results', 'docs']) {
      final v = body[k];
      if (v is List) return v;
      if (v is Map) {
        for (final k2 in ['items', 'results', 'docs']) {
          if (v[k2] is List) return v[k2] as List;
        }
      }
    }
  }
  throw const FormatException('expected a JSON list');
}
