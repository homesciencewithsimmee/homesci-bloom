/// Stable release versions use numeric components. Reject malformed input.
List<int>? parseReleaseVersion(String value) {
  final s = value.trim();
  if (!RegExp(r'^\d+(\.\d+){1,2}$').hasMatch(s)) return null;
  final parts = s.split('.').map(int.tryParse).toList();
  if (parts.any((p) => p == null)) return null;
  return parts.cast<int>();
}

bool isNewerRelease(String remote, String installed) {
  final r = parseReleaseVersion(remote);
  final c = parseReleaseVersion(installed);
  if (r == null || c == null) return false;
  for (var i = 0; i < 3; i++) {
    final rv = i < r.length ? r[i] : 0;
    final cv = i < c.length ? c[i] : 0;
    if (rv != cv) return rv > cv;
  }
  return false;
}

/// Student APKs have their own release tag and asset name.
Uri? studentUpdateUri(String version) {
  final parts = parseReleaseVersion(version);
  if (parts == null || parts.length != 3) return null;
  final tag = 'v${parts.join('.')}';
  return Uri.https('github.com',
      '/homesciencewithsimmee/homesci-bloom/releases/download/$tag/Home-Science-with-Simmee.apk');
}
