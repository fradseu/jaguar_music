/// Comparação de versões semânticas no formato "1.2.3" (aceita prefixo "v"
/// e ignora sufixos como "+5" ou "-beta").
class VersionUtils {
  VersionUtils._();

  static List<int> parse(String version) {
    var v = version.trim();
    if (v.startsWith('v') || v.startsWith('V')) v = v.substring(1);
    v = v.split('+').first.split('-').first;
    final parts = v.split('.').map((p) => int.tryParse(p) ?? 0).toList();
    while (parts.length < 3) {
      parts.add(0);
    }
    return parts;
  }

  /// > 0 se [a] é mais nova que [b], 0 se iguais, < 0 se mais antiga.
  static int compare(String a, String b) {
    final pa = parse(a);
    final pb = parse(b);
    final len = pa.length > pb.length ? pa.length : pb.length;
    for (var i = 0; i < len; i++) {
      final x = i < pa.length ? pa[i] : 0;
      final y = i < pb.length ? pb[i] : 0;
      if (x != y) return x.compareTo(y);
    }
    return 0;
  }

  static bool isNewer(String remote, String current) => compare(remote, current) > 0;
}
