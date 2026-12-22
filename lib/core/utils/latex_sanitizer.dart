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
  static final RegExp _currencyDollar = RegExp(r'\$\d[\d,]*(?:\.\d+)?(?:\s|$|[.,;?!])');

  /// Returns true if [raw] contains Markdown bold or any LaTeX math signal.
  static bool needsRichRender(String raw) => _hasMathSignal.hasMatch(raw);

  /// Normalizes legacy Symbol-font PUA glyphs (common in NCTB PDF OCR).
  static String normalizeGlyphs(String raw) => raw
      .replaceAll('\uF0B0', '°')
      .replaceAll('\uF0B1', '±')
      .replaceAll('\uF0D7', '×')
      .replaceAll('\uF0B8', '÷')
      .replaceAll('\uF02D', '−')
      .replaceAll('\uF03D', '=');

  /// Prepares a full Bangla/English/LaTeX string before block/inline tokenization.
  static String preprocessDocument(String raw) {
    var out = normalizeGlyphs(raw)
        .replaceAll(r'\r\n', '\n')
        .replaceAllMapped(_doubleEscapedCmd, (m) => '\\${m.group(1)}');

    // Protect currency like "$2,000" from being paired as a math delimiter.
    // Only escape if there is an odd number of single '$' signs or the '$'
    // clearly starts a currency amount followed by space/punctuation.
    out = out.replaceAllMapped(_currencyDollar, (m) {
      final token = m.group(0)!;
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
