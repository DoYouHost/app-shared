/// [raw] as a link the application may open, or `null`: https only, no
/// credentials in it, the default port, and a host that is one of [hosts] or a
/// subdomain of one. The comparison is on whole labels, so `evilgithub.com` and
/// `github.com.evil.com` are not `github.com`.
Uri? allowedLink(String? raw, Set<String> hosts) {
  final uri = Uri.tryParse(raw ?? '');
  if (uri == null || uri.scheme != 'https' || uri.userInfo.isNotEmpty) {
    return null;
  }
  if (uri.hasPort && uri.port != 443) return null;
  final host = uri.host.toLowerCase();
  final ok = hosts.any((h) {
    final allowed = h.toLowerCase();
    return host == allowed || host.endsWith('.$allowed');
  });
  return ok ? uri : null;
}
