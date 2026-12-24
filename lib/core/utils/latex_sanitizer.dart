/// Sanitizes bilingual Bangla + English + LaTeX question/chat strings so
/// `flutter_math_fork` renders crisp KaTeX without failing on Bangla inside
/// `$...$`, unbalanced `$`, double-escaped backslashes, unsupported macros,
/// or legacy Symbol-font PUA glyphs.
class LatexSanitizer {
  static final RegExp _banglaChar = RegExp(r'[\u0980-\u09FF]');
  static final RegExp _banglaTextMacro =
      RegExp(r'\\(?:text|mathrm|mathbf)\s*\{([^{}]*[\u0980-\u09FF][^{}]*)\}');
  static final RegExp _banglaRun =
      RegExp(r'[\u0980-\u09FF][\u0980-\u09FF\s।,;:?!\-–—()০-৯]*');
  static final RegExp _unclosedLeadingTex = RegExp(
    r'(^|[\s:(])(\\(?:lim|frac|int|sum|sqrt|vec|hat|sin|cos|tan|log|ln|theta|lambda|omega|alpha|beta|gamma|Delta|pi|text|mathbb)[^$\n]*)\$',
  );
  static final RegExp _doubleEscapedCmd = RegExp(
    r'\\\\(frac|sqrt|times|div|cdot|pm|mp|to|rightarrow|leftarrow|Rightarrow|Leftarrow|implies|iff|lim|int|sum|prod|sin|cos|tan|cot|sec|csc|log|ln|vec|hat|bar|overline|underline|text|mathrm|mathbf|mathbb|left|right|theta|alpha|beta|gamma|delta|Delta|omega|Omega|lambda|mu|sigma|pi|phi|psi|rho|tau|eta|epsilon|infty|degree|circ|leq|geq|neq|approx|equiv|in|subset|cup|cap)',
  );
  static final RegExp _hasMathSignal = RegExp(
    r'\$|\\\(|\\\[|\*\*|\\(?:frac|sqrt|times|cdot|vec|hat|lim|int|sum|theta|lambda|omega|alpha|beta|gamma|Delta|pi|sin|cos|tan|text|mathrm|mathbb)\b',
  );
  static final RegExp _currencyDollar =
      RegExp(r'\$\d[\d,]*(?:\.\d+)?(?:\s|$|[.,;?!])');
  static final RegExp _thousands = RegExp(r',\d');
  static final RegExp _leakedOcrPrefix = RegExp(
    r'^Question\s+Number:\s*\d+\s*Question\s+Stem\s+with\s+LaTeX\s+Math\s+Expressions:\s*',
    caseSensitive: false,
  );
  static final RegExp _quantumL =
      RegExp(r'\uF06C(?=\s*=\s*[0-3](?:\s*,|\s*$))');

  /// Returns true if [raw] contains Markdown bold or any LaTeX math signal.
  static bool needsRichRender(String raw) => _hasMathSignal.hasMatch(raw);

  /// A power typed as plain text: "x^7", "10^-3", "(a+b)^2", "x^{n}".
  static final RegExp _plainPower = RegExp(
    r'(\d+|[A-Za-z]+|[)\]])\^'
    r'(?:\{([+\-−]?[A-Za-z0-9]+)\}|\(([+\-−]?[A-Za-z0-9]+)\)|([+\-−]?\d+))'
    r'(?!\d|\.\d|\^|/\d)',
  );
  static final RegExp _digits = RegExp(r'^\d');
  static final RegExp _openPower = RegExp(r'\^[+\-−]?[({]?[A-Za-z0-9]*$');
  static final RegExp _openLetterPower = RegExp(r'\^[+\-−]?[({]?[A-Za-z]*$');
  static final RegExp _openBracketPower = RegExp(r'\^\([+\-−]?[A-Za-z0-9]*$');

  /// Many questions have no formula marks at all, only "x^7 + 1/5 x^2". Cuts
  /// such a text into its powers, as TeX, and the plain text around them. What
  /// nobody can read for sure ("x^1/2", "2^3^2") stays plain.
  static List<({String text, bool isTex})> plainPowers(String raw) {
    if (!raw.contains('^') || needsRichRender(raw)) {
      return [(text: raw, isTex: false)];
    }
    final parts = <({String text, bool isTex})>[];
    var from = 0;
    for (final m in _plainPower.allMatches(raw)) {
      final base = m.group(1)!;
      final before = raw.substring(0, m.start);
      final digits = _digits.hasMatch(base);
      final letters = !digits && base != ')' && base != ']';
      // The base is itself the end of a power: a chain.
      final open = digits
          ? _openPower
          : letters
              ? _openLetterPower
              : _openBracketPower;
      if (open.hasMatch(before)) continue;
      final power =
          (m.group(2) ?? m.group(3) ?? m.group(4)!).replaceAll('−', '-');
      // Units stand upright: "cm^3", and the s of "m/s^2".
      final unit = letters &&
          (base.length > 1 ||
              (base == 's' || base == 'm') && before.endsWith('/'));
      if (m.start > from) {
        parts.add((text: raw.substring(from, m.start), isTex: false));
      }
      parts.add(
          (text: '${unit ? '\\mathrm{$base}' : base}^{$power}', isTex: true));
      from = m.end;
    }
    if (from < raw.length) {
      parts.add((text: raw.substring(from), isTex: false));
    }
    return parts;
  }

  /// Normalizes legacy Symbol-font PUA glyphs (common in NCTB PDF OCR) and
  /// strips leaked OCR prompt prefixes on both plain-text and rich-math paths.
  static String normalizeGlyphs(String raw) => raw
      .replaceFirst(_leakedOcrPrefix, '')
      .replaceAll('\uF0B0', '°')
      .replaceAll('\uF0B1', '±')
      .replaceAll('\uF0D7', '×')
      .replaceAll('\uF0B8', '÷')
      .replaceAll('\uF02B', '+')
      .replaceAll('\uF02D', '−')
      .replaceAll('\uF03D', '=')
      .replaceAll('\uF0A3', '≤')
      .replaceAll('\uF0B3', '≥')
      .replaceAll('\uF0B9', '≠')
      .replaceAll(_quantumL, 'l')
      .replaceAll('\uF06C', 'λ')
      .replaceAll('\uF061', 'α')
      .replaceAll('\uF062', 'β')
      .replaceAll('\uF067', 'γ')
      .replaceAll('\uF064', 'δ')
      .replaceAll('\uF06D', 'μ')
      .replaceAll('\uF070', 'π')
      .replaceAll('\uF071', 'θ')
      .replaceAll('\uF072', 'ρ')
      .replaceAll('\uF073', 'σ')
      .replaceAll('\uF077', 'ω')
      .replaceAll('\uF044', 'Δ')
      .replaceAll('\uF057', 'Ω');

  /// Prepares a full Bangla/English/LaTeX string before block/inline tokenization.
  static String preprocessDocument(String raw) {
    var out = normalizeGlyphs(raw)
        .replaceAll(r'\r\n', '\n')
        .replaceAllMapped(_doubleEscapedCmd, (m) => '\\${m.group(1)}');

    // Protect currency like "$2,000" or "$5" from being paired as a math
    // delimiter, while preserving number-leading math like "$32 ft s^{-1}$"
    // or "$16 ft$" whose immediately next '$' on the line closes the span.
    out = out.replaceAllMapped(_currencyDollar, (m) {
      final token = m.group(0)!;
      final restOfLine = out.substring(m.end).split('\n').first;
      // "$2,000" is an amount; "$2, \frac{1}{6}$" is a list of numbers.
      if (!_thousands.hasMatch(token) &&
          _hasImmediateClosingMathDollar(restOfLine)) {
        return token;
      }
      return token.replaceFirst(r'$', r'\$');
    });

    // Fix missing opening '$' before raw LaTeX terminated by a single '$'
    // e.g. "\lim_{x\to 0}\frac{...}$ এর মান কত?" -> "$\lim_{x\to 0}\frac{...}$ এর মান কত?"
    final unescapedDollars = RegExp(r'(?<!\\)\$').allMatches(out).length;
    if (unescapedDollars.isOdd) {
      out = out.replaceAllMapped(_unclosedLeadingTex, (m) {
        return '${m.group(1)}\$${m.group(2)}\$';
      });
    }

    // Split Bangla text out of $...$ math expressions because flutter_math_fork
    // cannot render Bengali Unicode characters inside KaTeX math mode.
    out = out.replaceAllMapped(RegExp(r'(?<!\\)\$([^$\n]+?)(?<!\\)\$'), (m) {
      final inner = m.group(1)!;
      if (!_banglaChar.hasMatch(inner)) return m.group(0)!;
      return _splitBanglaOutOfInlineMath(inner);
    });

    return out;
  }

  static bool _hasImmediateClosingMathDollar(String restOfLine) {
    final idx = restOfLine.indexOf(r'$');
    if (idx <= 0) return false;
    final prev = restOfLine[idx - 1];
    // After a bracket a formula starts: "$2, or ($x$)" is a price first.
    if (r'\([{'.contains(prev) || prev.trim().isEmpty) return false;
    if (idx + 1 < restOfLine.length &&
        RegExp(r'\d').hasMatch(restOfLine[idx + 1])) {
      return false;
    }
    return true;
  }

  static String _splitBanglaOutOfInlineMath(String inner) {
    // First unwrap \text{...বাংলা...} into plain Bangla segments.
    var s = inner.replaceAllMapped(_banglaTextMacro, (m) => ' ${m.group(1)} ');
    final buffer = StringBuffer();
    var cursor = 0;
    for (final m in _banglaRun.allMatches(s)) {
      if (m.start > cursor) {
        final mathChunk = s.substring(cursor, m.start).trim();
        if (mathChunk.isNotEmpty) {
          buffer.write('\$$mathChunk\$ ');
        }
      }
      buffer.write('${m.group(0)!.trim()} ');
      cursor = m.end;
    }
    if (cursor < s.length) {
      final tail = s.substring(cursor).trim();
      if (tail.isNotEmpty) {
        buffer.write('\$$tail\$');
      }
    }
    return buffer.toString().trim();
  }

  /// Sanitizes a single TeX expression right before passing it to `Math.tex(...)`.
  static String sanitizeTexExpression(String tex) {
    var out = normalizeGlyphs(tex).trim();
    out = out
        .replaceAllMapped(_doubleEscapedCmd, (m) => '\\${m.group(1)}')
        .replaceAll(r'\degree', r'^\circ')
        .replaceAll('°', r'^\circ')
        .replaceAll(r'\implies', r'\Rightarrow')
        .replaceAll(r'\iff', r'\Leftrightarrow')
        .replaceAll(r'\rm ', r'\mathrm ')
        .replaceAll(r'\bf ', r'\mathbf ')
        // \ce{H2O} -> \mathrm{H2O} (flutter_math_fork has no mhchem extension)
        .replaceAllMapped(
          RegExp(r'\\ce\s*\{([^{}]+)\}'),
          (m) => '\\mathrm{${m.group(1)}}',
        )
        // _{{x\to 0}} -> _{x\to 0}
        .replaceAllMapped(
          RegExp(r'([_^])\{\{([^{}]+)\}\}'),
          (m) => '${m.group(1)}{${m.group(2)}}',
        )
        // Compact spaced exponents/subscripts like "y ^ { 2 }" -> "y^{2}"
        .replaceAllMapped(
          RegExp(r'\s*([_^])\s*\{\s*([^{}]+?)\s*\}'),
          (m) => '${m.group(1)}{${m.group(2)}}',
        );
    return out;
  }

  /// Human-readable Unicode fallback if `Math.tex` still fails on malformed OCR TeX.
  static String readableMathFallback(String tex) {
    var out = normalizeGlyphs(tex).trim();
    out = out
        .replaceAllMapped(
          RegExp(r'\\frac\s*\{([^{}]+)\}\s*\{([^{}]+)\}'),
          (m) => '(${m.group(1)})/(${m.group(2)})',
        )
        .replaceAllMapped(
          RegExp(r'\\sqrt\s*\{([^{}]+)\}'),
          (m) => '√(${m.group(1)})',
        )
        .replaceAllMapped(
          RegExp(r'\\(?:text|mathrm|mathbf|mathbb|ce)\s*\{([^{}]+)\}'),
          (m) => m.group(1)!,
        )
        .replaceAllMapped(
          RegExp(r'\\(?:vec|hat|bar)\s*\{?([A-Za-z])\}?'),
          (m) => m.group(1)!,
        )
        .replaceAll(r'\times', '×')
        .replaceAll(r'\cdot', '·')
        .replaceAll(r'\div', '÷')
        .replaceAll(r'\pm', '±')
        .replaceAll(r'\neq', '≠')
        .replaceAll(r'\leq', '≤')
        .replaceAll(r'\geq', '≥')
        .replaceAll(r'\approx', '≈')
        .replaceAll(r'\infty', '∞')
        .replaceAll(r'\to', '→')
        .replaceAll(r'\rightarrow', '→')
        .replaceAll(r'\Rightarrow', '⇒')
        .replaceAll(r'\implies', '⇒')
        .replaceAll(r'\in', '∈')
        .replaceAll(r'^\circ', '°')
        .replaceAll(r'\degree', '°')
        .replaceAll(r'\theta', 'θ')
        .replaceAll(r'\alpha', 'α')
        .replaceAll(r'\beta', 'β')
        .replaceAll(r'\gamma', 'γ')
        .replaceAll(r'\delta', 'δ')
        .replaceAll(r'\Delta', 'Δ')
        .replaceAll(r'\lambda', 'λ')
        .replaceAll(r'\omega', 'ω')
        .replaceAll(r'\Omega', 'Ω')
        .replaceAll(r'\mu', 'μ')
        .replaceAll(r'\sigma', 'σ')
        .replaceAll(r'\pi', 'π')
        .replaceAll(r'\phi', 'φ')
        .replaceAll(r'\left', '')
        .replaceAll(r'\right', '')
        .replaceAll(r'\$', r'$')
        .replaceAll('{', '')
        .replaceAll('}', '');
    return out;
  }
}
