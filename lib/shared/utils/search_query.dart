/// Case-insensitive, trimmed, partial match. An empty query matches everything.
bool matchesSearchQuery(String query, Iterable<String> candidates) {
  final normalized = query.trim().toLowerCase();
  if (normalized.isEmpty) return true;
  return candidates.any(
    (candidate) => candidate.toLowerCase().contains(normalized),
  );
}
