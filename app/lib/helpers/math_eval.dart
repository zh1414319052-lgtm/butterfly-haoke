import 'dart:math' as math;

/// Pure offline arithmetic & scientific expression evaluator for note labels.
class OfflineMathEvaluator {
  static String normalize(String raw) {
    return raw
        .replaceAll('＋', '+')
        .replaceAll('－', '-')
        .replaceAll('−', '-')
        .replaceAll('–', '-')
        .replaceAll('×', '*')
        .replaceAll('·', '*')
        .replaceAll('÷', '/')
        .replaceAll('／', '/')
        .replaceAll('（', '(')
        .replaceAll('）', ')')
        .replaceAll('＝', '=')
        .replaceAll('，', ',')
        .replaceAll('π', 'pi')
        .replaceAll('√', 'sqrt')
        .replaceAll('**', '^')
        .trim();
  }

  /// Evaluates a standalone math expression. Returns null on parse/domain error.
  static double? evaluate(String raw) {
    final normalized = normalize(raw);
    if (normalized.isEmpty) return null;
    try {
      final tokens = _tokenize(normalized);
      if (tokens.isEmpty) return null;
      final parser = _MathParser(tokens);
      final value = parser.parseExpression();
      if (!parser.isAtEnd || !value.isFinite) return null;
      return value;
    } catch (_) {
      return null;
    }
  }

  /// Formats a numeric result cleanly without ugly floating point artifacts.
  static String formatResult(double value) {
    if ((value - value.roundToDouble()).abs() < 1e-10 &&
        value.abs() < 1e15) {
      return value.round().toString();
    }
    final fixed = value.toStringAsFixed(8);
    return fixed
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  /// Extracts and evaluates an expression from [text] at [selectionStart..selectionEnd].
  /// Returns `(insertOffset, textToInsert, evaluatedResult)` or null.
  static ({int replaceStart, int replaceEnd, String replacement, String result})?
  evaluateInText(String text, int selectionStart, int selectionEnd) {
    final start = selectionStart.clamp(0, text.length);
    final end = selectionEnd.clamp(0, text.length);
    if (end > start) {
      final selected = text.substring(start, end);
      final trimmed = selected.trim();
      final hasEq = trimmed.endsWith('=') || trimmed.endsWith('＝');
      final expr = hasEq ? trimmed.substring(0, trimmed.length - 1) : trimmed;
      final value = evaluate(expr);
      if (value == null) return null;
      final formatted = formatResult(value);
      final replacement = hasEq ? '$selected$formatted' : '$selected = $formatted';
      return (
        replaceStart: start,
        replaceEnd: end,
        replacement: replacement,
        result: formatted,
      );
    }

    // Look at the current line up to cursor.
    final lineStart = text.lastIndexOf('\n', start > 0 ? start - 1 : 0) + 1;
    final segment = text.substring(lineStart, start);
    final trimmed = segment.trimRight();
    if (trimmed.isEmpty) return null;

    final hasTrailingEq = trimmed.endsWith('=') || trimmed.endsWith('＝');
    final candidate = hasTrailingEq
        ? trimmed.substring(0, trimmed.length - 1).trimRight()
        : trimmed;
    if (candidate.isEmpty) return null;

    // Try whole candidate first, then trailing math substring (e.g. "合计: 12*8").
    double? value = evaluate(candidate);
    if (value == null) {
      final match = RegExp(
        r'([0-9a-zA-Zπ√\.\+\-\*\/\^\%\(\)\s＋－−–×·÷／（）＝,]+)$',
      ).firstMatch(candidate);
      if (match != null) {
        final tail = match.group(1)?.trim() ?? '';
        if (tail.isNotEmpty) {
          value = evaluate(tail);
        }
      }
    }
    if (value == null) return null;
    final formatted = formatResult(value);
    final insertText = hasTrailingEq ? ' $formatted' : ' = $formatted';
    return (
      replaceStart: start,
      replaceEnd: start,
      replacement: insertText,
      result: formatted,
    );
  }

  static List<_Token> _tokenize(String input) {
    final tokens = <_Token>[];
    var i = 0;
    while (i < input.length) {
      final ch = input[i];
      if (ch == ' ' || ch == '\t' || ch == '\r' || ch == '\n') {
        i++;
        continue;
      }
      if (_isDigit(ch) || (ch == '.' && i + 1 < input.length && _isDigit(input[i + 1]))) {
        final start = i;
        var hasDot = ch == '.';
        i++;
        while (i < input.length) {
          final c = input[i];
          if (_isDigit(c)) {
            i++;
          } else if (c == '.' && !hasDot) {
            hasDot = true;
            i++;
          } else {
            break;
          }
        }
        final numVal = double.tryParse(input.substring(start, i));
        if (numVal == null) throw const FormatException('Invalid number');
        _maybeInsertImplicitMul(tokens, _TokenType.number);
        tokens.add(_Token(_TokenType.number, number: numVal));
        continue;
      }
      if (_isAlpha(ch)) {
        final start = i;
        i++;
        while (i < input.length && (_isAlpha(input[i]) || _isDigit(input[i]))) {
          i++;
        }
        final ident = input.substring(start, i).toLowerCase();
        _maybeInsertImplicitMul(tokens, _TokenType.ident);
        tokens.add(_Token(_TokenType.ident, text: ident));
        continue;
      }
      switch (ch) {
        case '+':
          tokens.add(const _Token(_TokenType.plus));
        case '-':
          tokens.add(const _Token(_TokenType.minus));
        case '*':
          tokens.add(const _Token(_TokenType.star));
        case '/':
          tokens.add(const _Token(_TokenType.slash));
        case '%':
          tokens.add(const _Token(_TokenType.percent));
        case '^':
          tokens.add(const _Token(_TokenType.caret));
        case '(':
          _maybeInsertImplicitMul(tokens, _TokenType.lParen);
          tokens.add(const _Token(_TokenType.lParen));
        case ')':
          tokens.add(const _Token(_TokenType.rParen));
        case ',':
          tokens.add(const _Token(_TokenType.comma));
        default:
          throw FormatException('Unexpected character: $ch');
      }
      i++;
    }
    return tokens;
  }

  static void _maybeInsertImplicitMul(List<_Token> tokens, _TokenType next) {
    if (tokens.isEmpty) return;
    final prev = tokens.last.type;
    final prevIsValue = prev == _TokenType.number || prev == _TokenType.rParen;
    if (prevIsValue &&
        (next == _TokenType.ident || next == _TokenType.lParen)) {
      tokens.add(const _Token(_TokenType.star));
    }
  }

  static bool _isDigit(String c) {
    final code = c.codeUnitAt(0);
    return code >= 48 && code <= 57;
  }

  static bool _isAlpha(String c) {
    final code = c.codeUnitAt(0);
    return (code >= 65 && code <= 90) || (code >= 97 && code <= 122);
  }
}

enum _TokenType {
  number,
  ident,
  plus,
  minus,
  star,
  slash,
  percent,
  caret,
  lParen,
  rParen,
  comma,
}

class _Token {
  final _TokenType type;
  final double? number;
  final String? text;

  const _Token(this.type, {this.number, this.text});
}

class _MathParser {
  final List<_Token> _tokens;
  int _pos = 0;

  _MathParser(this._tokens);

  bool get isAtEnd => _pos >= _tokens.length;
  _Token get _current => _tokens[_pos];

  bool _match(_TokenType type) {
    if (!isAtEnd && _current.type == type) {
      _pos++;
      return true;
    }
    return false;
  }

  double parseExpression() {
    var left = _parseTerm();
    while (!isAtEnd) {
      if (_match(_TokenType.plus)) {
        left += _parseTerm();
      } else if (_match(_TokenType.minus)) {
        left -= _parseTerm();
      } else {
        break;
      }
    }
    return left;
  }

  double _parseTerm() {
    var left = _parsePower();
    while (!isAtEnd) {
      if (_match(_TokenType.star)) {
        left *= _parsePower();
      } else if (_match(_TokenType.slash)) {
        final right = _parsePower();
        if (right == 0) throw const FormatException('Division by zero');
        left /= right;
      } else if (_match(_TokenType.percent)) {
        final right = _parsePower();
        if (right == 0) throw const FormatException('Modulo by zero');
        left %= right;
      } else {
        break;
      }
    }
    return left;
  }

  double _parsePower() {
    final base = _parseUnary();
    if (_match(_TokenType.caret)) {
      final exponent = _parsePower();
      return math.pow(base, exponent).toDouble();
    }
    return base;
  }

  double _parseUnary() {
    if (_match(_TokenType.plus)) return _parseUnary();
    if (_match(_TokenType.minus)) return -_parseUnary();
    return _parsePrimary();
  }

  double _parsePrimary() {
    if (isAtEnd) throw const FormatException('Unexpected end');
    final token = _current;
    if (token.type == _TokenType.number) {
      _pos++;
      return token.number!;
    }
    if (token.type == _TokenType.lParen) {
      _pos++;
      final value = parseExpression();
      if (!_match(_TokenType.rParen)) {
        throw const FormatException('Missing )');
      }
      return value;
    }
    if (token.type == _TokenType.ident) {
      _pos++;
      final name = token.text!;
      if (name == 'pi') return math.pi;
      if (name == 'e') return math.e;
      if (!_match(_TokenType.lParen)) {
        throw FormatException('Unknown constant: $name');
      }
      final args = <double>[];
      if (!_match(_TokenType.rParen)) {
        args.add(parseExpression());
        while (_match(_TokenType.comma)) {
          args.add(parseExpression());
        }
        if (!_match(_TokenType.rParen)) {
          throw const FormatException('Missing )');
        }
      }
      return _callFunction(name, args);
    }
    throw const FormatException('Unexpected token');
  }

  double _callFunction(String name, List<double> args) {
    if (args.length == 1) {
      final x = args[0];
      return switch (name) {
        'sqrt' => math.sqrt(x),
        'abs' => x.abs(),
        'sin' => math.sin(x),
        'cos' => math.cos(x),
        'tan' => math.tan(x),
        'asin' => math.asin(x),
        'acos' => math.acos(x),
        'atan' => math.atan(x),
        'ln' => math.log(x),
        'log' => math.log(x) / math.ln10,
        'exp' => math.exp(x),
        'round' => x.roundToDouble(),
        'floor' => x.floorToDouble(),
        'ceil' => x.ceilToDouble(),
        _ => throw FormatException('Unknown function: $name'),
      };
    }
    if (args.length == 2) {
      return switch (name) {
        'pow' => math.pow(args[0], args[1]).toDouble(),
        'min' => math.min(args[0], args[1]),
        'max' => math.max(args[0], args[1]),
        'log' => math.log(args[1]) / math.log(args[0]),
        _ => throw FormatException('Unknown function: $name'),
      };
    }
    throw FormatException('Wrong argument count for $name');
  }
}
