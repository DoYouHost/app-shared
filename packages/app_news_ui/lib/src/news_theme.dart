import 'package:dash_kit/dash_kit.dart';
import 'package:flutter/painting.dart' show Color;

String _rgba(Color c, [double? alpha]) =>
    'rgba(${(c.r * 255).round()},${(c.g * 255).round()},${(c.b * 255).round()},${alpha ?? c.a})';

/// The stylesheet a post's page starts from, drawn from the application's own
/// tokens, so a post reads like the screens around it. A post may override it.
///
/// [scale] is the system's text scale. The web view is held at 100 % so that it
/// is applied here once, not here and again by the view.
String newsThemeCss(DashTokens t, {required double scale}) {
  String px(double n) => '${(n * scale).toStringAsFixed(1)}px';
  return '''
html,body{margin:0;padding:0;background:transparent}
body{font-family:system-ui,-apple-system,Roboto,sans-serif;font-size:${px(15)};line-height:1.5;color:${_rgba(t.textSecondary)};overflow-wrap:anywhere}
.pad{padding:16px 16px 32px}
h1{font-size:${px(24)};line-height:1.25;color:${_rgba(t.textPrimary)};margin:0 0 12px}
h2,h3{color:${_rgba(t.textPrimary)};line-height:1.3;margin:20px 0 8px}
h2{font-size:${px(18)}}
h3{font-size:${px(16)}}
p{margin:0 0 12px}
ul,ol{margin:0 0 12px;padding-left:20px}
a{color:${_rgba(t.accentInk)};text-decoration:underline}
img{display:block;max-width:100%;height:auto;border-radius:12px}
img.hero{width:100%;border-radius:0}
table{border-collapse:collapse;width:100%}
td,th{border:1px solid ${_rgba(t.hairline)};padding:6px 8px;text-align:left}
.meta{display:flex;flex-wrap:wrap;align-items:center;gap:6px 8px;margin-bottom:8px}
.pill{font-size:${px(11)};font-weight:600;padding:2px 8px;border-radius:99px;border:1px solid currentColor}
.important{color:${_rgba(t.warningInk)};background:${_rgba(t.warning, 0.14)}}
.critical{color:${_rgba(t.dangerInk)};background:${_rgba(t.danger, 0.14)}}
.date{font-family:ui-monospace,monospace;font-size:${px(11)};color:${_rgba(t.textTertiary)}}
a.news-video{display:block;position:relative;text-decoration:none}
a.news-video img{width:100%}
a.news-video::after{content:"";position:absolute;left:50%;top:50%;width:56px;height:56px;margin:-28px 0 0 -28px;border-radius:50%;background:rgba(0,0,0,.65)}
a.news-video::before{content:"";position:absolute;left:50%;top:50%;margin:-11px 0 0 -7px;border-left:18px solid #fff;border-top:11px solid transparent;border-bottom:11px solid transparent;z-index:1}
a.btn{display:inline-block;margin-top:8px;padding:12px 16px;border-radius:12px;border:1px solid ${_rgba(t.hairline)};color:${_rgba(t.accentInk)};font-weight:700;text-decoration:none}
''';
}
