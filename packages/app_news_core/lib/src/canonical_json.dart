import 'dart:convert';
import 'dart:typed_data';

/// The bytes a feed signature covers: Python's
/// `json.dumps(value, sort_keys=True, separators=(",", ":"), ensure_ascii=False)`
/// as UTF-8, which is also what bambuddy's own announcement feed signs, so a
/// second implementation has a reference to check against.
///
/// Integers only. A float has more than one spelling across languages and a
/// signature that depends on which one a library picked is not a signature.
/// Keys sort by code point, which is not the UTF-16 order Dart's `String`
/// comparison gives once a key holds a character above U+FFFF.
Uint8List canonicalJson(Object? value) {
  final out = StringBuffer();
  _write(out, value, 0);
  return Uint8List.fromList(utf8.encode(out.toString()));
}

/// Deeper than any real feed (a post's file sits seven levels down). The check
/// runs before a signature is verified, on bytes anybody can send, and a file
/// of 200 000 brackets fits under the size limit and overflows the stack.
const _maxDepth = 64;

void _write(StringBuffer out, Object? v, int depth) {
  if ((v is List || v is Map) && depth > _maxDepth) {
    throw ArgumentError.value(depth, 'depth', 'nested deeper than $_maxDepth');
  }
  switch (v) {
    case null:
      out.write('null');
    case bool b:
      out.write(b ? 'true' : 'false');
    case int n:
      out.write(n);
    case String s:
      _writeString(out, s);
    case List<Object?> list:
      out.write('[');
      for (var i = 0; i < list.length; i++) {
        if (i > 0) out.write(',');
        _write(out, list[i], depth + 1);
      }
      out.write(']');
    case Map<Object?, Object?> map:
      final keys = map.keys.map((k) {
        if (k is! String) {
          throw ArgumentError.value(k, 'key', 'JSON keys are strings');
        }
        return k;
      }).toList()..sort(_compareCodePoints);
      out.write('{');
      for (var i = 0; i < keys.length; i++) {
        if (i > 0) out.write(',');
        _writeString(out, keys[i]);
        out.write(':');
        _write(out, map[keys[i]], depth + 1);
      }
      out.write('}');
    default:
      throw ArgumentError.value(v, 'value', 'not representable: integers only');
  }
}

int _compareCodePoints(String a, String b) {
  final x = a.runes.iterator, y = b.runes.iterator;
  while (true) {
    final hasX = x.moveNext(), hasY = y.moveNext();
    if (!hasX || !hasY) return hasX == hasY ? 0 : (hasX ? 1 : -1);
    if (x.current != y.current) return x.current.compareTo(y.current);
  }
}

/// Escapes only what JSON requires, like Python with `ensure_ascii=False`. A
/// lone surrogate is refused: `utf8.encode` would turn it into U+FFFD and two
/// different strings would then sign the same bytes.
void _writeString(StringBuffer out, String s) {
  out.write('"');
  for (var i = 0; i < s.length; i++) {
    final c = s.codeUnitAt(i);
    if (c >= 0xD800 && c <= 0xDBFF) {
      final next = i + 1 < s.length ? s.codeUnitAt(i + 1) : 0;
      if (next < 0xDC00 || next > 0xDFFF) throw _lone(s);
      out.writeCharCode(c);
      out.writeCharCode(next);
      i++;
      continue;
    }
    if (c >= 0xDC00 && c <= 0xDFFF) throw _lone(s);
    switch (c) {
      case 0x22:
        out.write(r'\"');
      case 0x5c:
        out.write(r'\\');
      case 0x08:
        out.write(r'\b');
      case 0x0c:
        out.write(r'\f');
      case 0x0a:
        out.write(r'\n');
      case 0x0d:
        out.write(r'\r');
      case 0x09:
        out.write(r'\t');
      case < 0x20:
        out.write('\\u${c.toRadixString(16).padLeft(4, '0')}');
      default:
        out.writeCharCode(c);
    }
  }
  out.write('"');
}

FormatException _lone(String s) =>
    const FormatException('a lone surrogate cannot be signed');
