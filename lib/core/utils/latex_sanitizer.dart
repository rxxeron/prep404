import 'formula_marks.dart';

/// Sanitizes bilingual Bangla + English + LaTeX question/chat strings so
/// `flutter_math_fork` renders crisp KaTeX without failing on Bangla inside
/// `$...$`, unbalanced `$`, double-escaped backslashes, unsupported macros,
/// or legacy Symbol-font PUA glyphs.
class LatexSanitizer {
  static final RegExp _banglaChar = RegExp(r'[\u0980-\u09FF]');
  static final RegExp _banglaDigits = RegExp(
      r"(?<![\u0980-\u09E5\u09F0-\u09FF][.,'’\s\-০-৯]{0,6})(?<![০-৯])[০-৯]+");
  static final RegExp _onlySigns = RegExp(r'^[/(),.;:\[\]+=×√%\-]+$');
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
      RegExp(r'\$\d[\d,]*(?:\.\d+)?(?:\s|$|[.,;?!](?!\d))');
  static final RegExp _thousands = RegExp(r',\d');

  /// "$5!$" and "$1,00,000$" are numbers between marks, not amounts.
  static final RegExp _numberEnd = RegExp(r'^[\d,.!?]*\$(?!\d)');
  static final RegExp _leakedOcrPrefix = RegExp(
    r'^Question\s+Number:\s*\d+\s*Question\s+Stem\s+with\s+LaTeX\s+Math\s+Expressions:\s*',
    caseSensitive: false,
  );
  static final RegExp _quantumL =
      RegExp(r'\uF06C(?=\s*=\s*[0-3](?:\s*,|\s*$))');

  /// Returns true if [raw] contains Markdown bold or any LaTeX math signal.
  static bool needsRichRender(String raw) =>
      _hasMathSignal.hasMatch(raw) || FormulaMarks.isNeeded(raw);

  /// A power typed as plain text: "x^7", "10^-3", "(a+b)^2", "x^{n}".
  static final RegExp _plainPower = RegExp(
    r'(?<!_\w*)(\d+|[A-Za-z]+|[)\]])\^'
    r'(?:\{([+\-−]?[A-Za-z0-9]+)\}|\(([+\-−]?[A-Za-z0-9]+)\)|([+\-−]?\d+)|([A-Za-z])(?![A-Za-z0-9(]))'
    r'(?!\d|\.\d|\^|/\d)',
  );

  /// "a^b" may also be a sign of a program or of logic, "2^n" and "e^x" not.
  static final RegExp _letterPower = RegExp(r'^(?:\d+|[)\]e])\^|\^[nmkxt]$');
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
    return _powers(raw);
  }

  static List<({String text, bool isTex})> _powers(String raw) {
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
      if (m.group(5) != null && !_letterPower.hasMatch(m.group(0)!)) continue;
      final power = (m.group(2) ?? m.group(3) ?? m.group(4) ?? m.group(5)!)
          .replaceAll('−', '-');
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
      if (token.trimRight() == token && _numberEnd.hasMatch(restOfLine)) {
        return token;
      }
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
    if (unescapedDollars.isOdd && unescapedDollars > 1) {
      out = out.replaceAllMapped(_unclosedLeadingTex, (m) {
        return '${m.group(1)}\$${m.group(2)}\$';
      });
    }
    if (unescapedDollars == 1) out = _withoutLoneDollar(out);

    // Formulas that were stored without their marks.
    out = FormulaMarks.mark(out);

    // "x^2" beside a formula that has its marks.
    if (out.contains('^')) {
      out = FormulaMarks.outside(
          out,
          (s) => !s.contains('^')
              ? s
              : [for (final p in _powers(s)) p.isTex ? '\$${p.text}\$' : p.text]
                  .join()
                  .replaceAll(r'$$', r'$ $'));
    }

    // Split Bangla text out of $...$ math expressions because flutter_math_fork
    // cannot render Bengali Unicode characters inside KaTeX math mode.
    out = out.replaceAllMapped(
        RegExp(r'\$\$[^$]+\$\$|(?<!\\)\$([^$\n]+?)(?<!\\)\$'), (m) {
      final inner = m.group(1);
      if (inner == null || !_banglaChar.hasMatch(inner)) return m.group(0)!;
      return _splitBanglaOutOfInlineMath(inner);
    });

    return FormulaMarks.repair(out);
  }

  /// "= 2$" and "$x + 2y = 10" lost one mark of the pair. "$5" and "5$" are
  /// amounts of money.
  static String _withoutLoneDollar(String raw) {
    final text = raw.trim();
    final money = RegExp(r'^\$\s*\d|^[\d.,]+\s*\$$').hasMatch(text);
    if (money && !text.contains('=') ||
        !text.startsWith(r'$') && !text.endsWith(r'$')) {
      return raw;
    }
    final rest = text.replaceAll(RegExp(r'(?<!\\)\$'), '').trim();
    return rest.contains('{')
        ? rest
        : rest.replaceFirst(RegExp(r'^\}\s*'), '').trim();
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
    // "(১১১১০)_২": digits belong to the formula, unless they are part of a
    // note such as "[চ. বো. '০৯]".
    if (s.contains(RegExp(r'[\\_^]'))) {
      s = s.replaceAllMapped(
          _banglaDigits,
          (m) => String.fromCharCodes(
              m.group(0)!.codeUnits.map((c) => c - 0x09E6 + 0x30)));
      if (!_banglaChar.hasMatch(s)) return '\$${s.trim()}\$';
    }
    final buffer = StringBuffer();
    // A sign between two words needs no marks: "দূরত্ব / সময়".
    String piece(String chunk) =>
        _onlySigns.hasMatch(chunk) ? chunk : '\$$chunk\$';
    var cursor = 0;
    for (final m in _banglaRun.allMatches(s)) {
      if (m.start > cursor) {
        final mathChunk = s.substring(cursor, m.start).trim();
        if (mathChunk.isNotEmpty) buffer.write('${piece(mathChunk)} ');
      }
      buffer.write('${m.group(0)!.trim()} ');
      cursor = m.end;
    }
    if (cursor < s.length) {
      final tail = s.substring(cursor).trim();
      if (tail.isNotEmpty) {
        buffer.write(piece(tail));
      }
    }
    return buffer.toString().trim();
  }

  static final RegExp _ranInto = RegExp(
      r'\\(mu|[Oo]mega|cdot|times|equiv|angle|triangle|uparrow|downarrow|rightarrow|pi|theta|alpha|beta|gamma|lambda|sigma|rho|Delta|circ|degree)'
      r'(?!lti|tch|le|right|down|tail|(?:eq|[spq])(?![A-Za-z]))(?=[A-Za-z])');

  /// "0.5\mum" is "0.5\mu m": the name ran into the letter after it.
  static String apart(String tex) =>
      tex.replaceAllMapped(_ranInto, (m) => '${m.group(0)} ');

  static final RegExp _chemistry =
      RegExp(r'\\ce\s*\{((?:[^{}]|\{(?:[^{}]|\{[^{}]*\})*\})*)\}');

  /// flutter_math_fork has no chemistry commands: `\ce{H2O}` becomes
  /// `\mathrm{H_{2}O}`.
  static String _formulaOf(String chemistry) => chemistry
      .replaceAllMapped(
          RegExp(r'->\s*\[([^\]]*)\](?:\s*\[([^\]]*)\])?'),
          (m) =>
              ' \\xrightarrow${m.group(2) == null ? '' : '[${m.group(2)}]'}{${m.group(1)}} ')
      .replaceAll('<=>', r' \rightleftharpoons ')
      .replaceAll('->', r' \rightarrow ')
      .replaceAllMapped(
          RegExp(r'(?<=[A-Za-z)\]])\d+'), (m) => '_{${m.group(0)}}')
      .replaceAllMapped(RegExp(r'\^(\d*[+\-])'), (m) => '^{${m.group(1)}}');

  static final RegExp _hasPower =
      RegExp(r'\^\s*(?:\{(?:[^{}]|\{[^{}]*\})*\}|[^{}\s\\])\s*$');

  /// Sanitizes a single TeX expression right before passing it to `Math.tex(...)`.
  static String sanitizeTexExpression(String tex) {
    var out = apart(normalizeGlyphs(tex).trim())
        .replaceAllMapped(_doubleEscapedCmd, (m) => '\\${m.group(1)}');
    out = out
        // "10^2 °C" has a power already.
        .replaceAllMapped(
            RegExp(r'\^?\s*(?:\\degree(?![A-Za-z])|°)'),
            (m) => _hasPower.hasMatch(m.input.substring(0, m.start))
                ? r'{}^{\circ}'
                : r'^{\circ}')
        .replaceAllMapped(
            RegExp(r'\s\^\s*\{?\s*\\circ(?![A-Za-z])\s*\}?'),
            (m) => _hasPower.hasMatch(m.input.substring(0, m.start))
                ? r'{}^{\circ}'
                : m.group(0)!)
        .replaceAll(RegExp(r'\\AA(?![A-Za-z])'), r'\text{Å}')
        .replaceAllMapped(
            _chemistry, (m) => '\\mathrm{${_formulaOf(m.group(1)!)}}')
        .replaceAll('->', r'\to ')
        .replaceAll(r'\implies', r'\Rightarrow')
        .replaceAll(r'\iff', r'\Leftrightarrow')
        .replaceAll(r'\rm ', r'\mathrm ')
        .replaceAll(r'\bf ', r'\mathbf ')
        // _{{x\to 0}} -> _{x\to 0}
        .replaceAllMapped(
          RegExp(r'([_^])\{\{([^{}]+)\}\}'),
          (m) => '${m.group(1)}{${m.group(2)}}',
        )
        // Compact spaced exponents/subscripts like "y ^ { 2 }" -> "y^{2}"
        .replaceAllMapped(
          RegExp(r'(?<!\\)\s*([_^])\s*\{\s*([^{}]+?)\s*\}'),
          (m) => '${m.group(1)}{${m.group(2)}}',
        );
    return out;
  }

  static const _names = {
    'times': '×', 'cdot': '·', 'div': '÷', 'pm': '±', 'mp': '∓', //
    'neq': '≠', 'ne': '≠', 'leq': '≤', 'le': '≤', 'leqslant': '≤',
    'geq': '≥', 'ge': '≥', 'geqslant': '≥', 'approx': '≈', 'equiv': '≡',
    'sim': '~', 'propto': '∝', 'infty': '∞', 'to': '→', 'rightarrow': '→',
    'longrightarrow': '→', 'xrightarrow': '→', 'leftarrow': '←',
    'Rightarrow': '⇒', 'implies': '⇒', 'Leftrightarrow': '⇔', 'iff': '⇔',
    'rightleftharpoons': '⇌', 'uparrow': '↑', 'downarrow': '↓', 'in': '∈',
    'notin': '∉', 'int': '∫', 'sum': '∑', 'prod': '∏', 'surd': '√',
    'sqrt': '√', 'circ': '°', 'degree': '°', 'angle': '∠', 'triangle': '△',
    'therefore': '∴', 'because': '∵', 'perp': '⊥', 'parallel': '∥',
    'cap': '∩', 'cup': '∪', 'subset': '⊂', 'subseteq': '⊆', 'supset': '⊃',
    'setminus': '∖', 'emptyset': '∅', 'partial': '∂', 'nabla': '∇',
    'ldots': '…', 'dots': '…', 'cdots': '…', 'bullet': '•', 'prime': '′',
    'theta': 'θ', 'alpha': 'α', 'beta': 'β', 'gamma': 'γ', 'delta': 'δ',
    'epsilon': 'ε', 'varepsilon': 'ε', 'eta': 'η', 'kappa': 'κ',
    'lambda': 'λ', 'mu': 'μ', 'nu': 'ν', 'pi': 'π', 'rho': 'ρ', 'sigma': 'σ',
    'tau': 'τ', 'phi': 'φ', 'varphi': 'φ', 'chi': 'χ', 'psi': 'ψ',
    'omega': 'ω', 'Delta': 'Δ', 'Gamma': 'Γ', 'Lambda': 'Λ', 'Sigma': 'Σ',
    'Phi': 'Φ', 'Psi': 'Ψ', 'Omega': 'Ω',
  };

  /// These only say how something looks.
  static final RegExp _looks = RegExp(
      r'^(?:[dt]?frac|left|right|[bB]igg?[lr]?|displaystyle|textstyle|limits|nolimits|hline|quad|qquad|boxed|fbox|underline|overline|rm|bf|it|ce|vec|hat|bar|dot|operatorname|(?:text|math)[a-z]*)$');

  /// Human-readable Unicode fallback if `Math.tex` still fails on malformed OCR TeX.
  static String readableMathFallback(String tex) => normalizeGlyphs(tex)
      .trim()
      .replaceAll(
          RegExp(r'\\(?:begin|end)\s*\{[^{}]*\}(?:\{[lcr|\s]*\})?'), ' ')
      .replaceAll(RegExp(r'\\\\'), '\n')
      .replaceAll(RegExp(r'(?<!\\)&'), ' ')
      .replaceAllMapped(
        RegExp(r'\\[dt]?frac\s*\{([^{}]+)\}\s*\{([^{}]+)\}'),
        (m) => '(${m.group(1)})/(${m.group(2)})',
      )
      .replaceAllMapped(
        RegExp(r'\\sqrt\s*\{([^{}]+)\}'),
        (m) => '√(${m.group(1)})',
      )
      .replaceAll(
          RegExp(r'\^\s*\{?\s*\\(?:circ|degree)(?![A-Za-z])\s*\}?'), '°')
      // Whole names: "\in" is not the beginning of "\int".
      .replaceAllMapped(RegExp(r'\\([A-Za-z]+)'), (m) {
        final name = m.group(1)!;
        return _names[name] ?? (_looks.hasMatch(name) ? '' : name);
      })
      .replaceAll(RegExp(r'\\[,;:! ]'), ' ')
      .replaceAll('\\', '')
      .replaceAll('{', '')
      .replaceAll('}', '')
      .replaceAll(RegExp(r'[ \t]{2,}'), ' ')
      .trim();
}
