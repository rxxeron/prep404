import 'package:flutter_math_fork/tex.dart';

import 'latex_sanitizer.dart';

/// Many questions were stored with their formulas but without the marks around
/// them: `\int \frac{1}{x} dx = ?` instead of `$\int \frac{1}{x} dx$ = ?`. The
/// learner then reads the code. This puts the marks back, and repairs matrices
/// that lost the marks between their rows and columns.
///
/// What is already between marks stays as it is. So does code that a question
/// is about: `printf("\n")`, or `<br>` as an answer.
class FormulaMarks {
  FormulaMarks._();

  /// What only a formula has: a command, `^{` or `_{`, an integral with limits,
  /// `e^(2x)`, `H_2SO_4`, `(CH_3)_2` or `x_1`.
  static final RegExp _command =
      RegExp(r'\\[A-Za-z]|[\^_]\{|[∫∑∏][₀-₉₋]*\s*[_^]|[\w)\]₀-₉]\^\('
          r'|(?<![A-Za-z_])(?:(?:[A-Z][a-z]?\d*)+|[a-z])_\d|[)\]]_\d'
          r'|(?<![A-Za-z_])[A-Za-z]_[A-Za-z](?:[a-z]{1,3})?(?![A-Za-z_])'
          // "11.2 × 10^3"
          r'|\d\s*[×xX*]\s*10\s*\^');
  static final RegExp _marked = RegExp(
      r'\$\$[\s\S]+?\$\$|(?<!\\)\$[^$\n]+?(?<!\\)\$|\\\(.+?\\\)|\\\[[\s\S]+?\\\]'
      // Code: `a_1`, or a block of it. LaTeX in there is a formula after all.
      r'|```(?![^`]*\\[A-Za-z]{2})[^`]+```'
      r'|(?<![\w`])`(?![^`\n]*\\[A-Za-z]{2})[^`\n]+`(?![\w`])');
  static final RegExp _program = RegExp(
      r'printf|scanf|\bcout\b|\bcin\b|#include|\bmain\s*\('
      r'|\b(?:int|float|char|double)\s+[a-z_]\w*\s*[;=,\[]|`[^`\n]*(?:<[a-z/]|\\n)[^`\n]*`');

  /// `\n` or `\t` as an answer in a question about programming.
  static final RegExp _escapeOnly =
      RegExp(r'''^[\s"'`(]*\\[abfnrtv0][\s"'`).]*$''');

  /// `a_1` alone may be the name of a variable.
  static final RegExp _nameOnly = RegExp(r'''^[\s"'`(]*[a-z]\w*[\s"'`).;]*$''');

  /// True for text that a learner would otherwise see as code.
  static bool isNeeded(String raw) =>
      _command.hasMatch(raw) || raw.contains('<') && _tags(raw) != raw;

  /// The same few texts are drawn again and again while a learner scrolls.
  static final Map<String, String> _done = {};

  static String mark(String source) {
    if (!isNeeded(source)) return source;
    if (_done.length > 400) _done.clear();
    return _done[source] ??= _mark(source);
  }

  static String _mark(String source) {
    if (_program.hasMatch(source) ||
        _escapeOnly.hasMatch(source) ||
        _nameOnly.hasMatch(source)) {
      return source;
    }
    var text = _tags(source
        .replaceAllMapped(
            RegExp(r'```\w*([^`]*\\[A-Za-z]{2}[^`]*)```'), (m) => m.group(1)!)
        .replaceAll(RegExp(r'```(?:latex|tex)'), ' '));
    if (!_command.hasMatch(text)) return text;
    text = _drawings(LatexSanitizer.apart(text))
        // "6.02 x 10^23"
        .replaceAllMapped(RegExp(r'(?<=\d)(\s*)[xX*](\s*)(?=10\s*\^)'),
            (m) => '${m.group(1)}×${m.group(2)}')
        .replaceAll(r'\textbackslash', r'\backslash ')
        // "\\[4pt]" that lost a bracket on the way.
        .replaceAll(RegExp(r'\\\$\d+pt\]'), r'\\')
        // The scanner sometimes repeats itself.
        .replaceAllMapped(RegExp(r'(\\[a-z]+)(?:\s*\1(?![A-Za-z])){3,}'),
            (m) => '${m.group(1)} ')
        // "\$10,000\text{ kg}$" is a mass, not an amount of money.
        .replaceAllMapped(
            RegExp(
                r'\\\$([^$\n\u0980-\u09FF]*\\[A-Za-z]+[^$\n\u0980-\u09FF]*)(?<!\\)\$'),
            (m) => '\$${m.group(1)}\$')
        .replaceAllMapped(
            RegExp(r'\\(begin|end)\{(?:align|equation|gather|eqnarray)\*?\}'),
            (m) => '\\${m.group(1)}{aligned}');
    text = _wordArrows(_wordTables(_wordFractions(_wordGroups(text))));
    text = _oneLine(_orphans(_matrices(text)));
    text = _bold(outside(text, _plainMarkup));
    return outside(text, _segment);
  }

  /// Whether the formula can be drawn.
  static bool _draws(String tex) {
    try {
      TexParser(LatexSanitizer.sanitizeTexExpression(tex),
              const TexParserSettings())
          .parse();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Changes only what is not between marks.
  static String outside(String text, String Function(String) change) {
    final out = StringBuffer();
    var at = 0;
    void write(String part, {required bool last}) {
      final now = change(part);
      // Two formulas side by side: "$a$$b$" would read as "$$".
      if (at > 0 && now.startsWith(r'$')) out.write(' ');
      out.write(now);
      if (!last && now.endsWith(r'$') && !now.endsWith(r'\$')) out.write(' ');
    }

    for (final m in _marked.allMatches(text)) {
      write(text.substring(at, m.start), last: false);
      out.write(m.group(0));
      at = m.end;
    }
    write(text.substring(at), last: true);
    return out.toString();
  }

  // ---- Bangla words where a formula would be ----

  static String _words(String s) => s
      .replaceAllMapped(RegExp(r'\\text\w*\s*\{([^{}]*)\}'), (m) => m.group(1)!)
      .trim();

  /// `\frac{\text{দূরত্ব}}{\text{সময়}}`: Bangla can't be drawn in a formula.
  static String _wordFractions(String text) {
    if (!_bangla.hasMatch(text)) return text;
    final frac = RegExp(r'\\[dt]?frac\s*\{');
    var out = text;
    var from = 0;
    while (true) {
      final m = frac.allMatches(out, from).firstOrNull;
      if (m == null) return out;
      from = m.end;
      final first = _group(out, m.end - 1);
      if (first < 0) continue;
      var k = first;
      while (k < out.length && out[k] == ' ') {
        k++;
      }
      final second = k < out.length && out[k] == '{' ? _group(out, k) : -1;
      if (second < 0) continue;
      final a = _words(out.substring(m.end, first - 1));
      final b = _words(out.substring(k + 1, second - 1));
      if (!_bangla.hasMatch(a) && !_bangla.hasMatch(b)) continue;
      String side(String s) =>
          RegExp(r'[\s+\-−×÷*/·=]').hasMatch(s) ? '($s)' : s;
      out = '${out.substring(0, m.start)}${side(a)} / ${side(b)}'
          '${out.substring(second)}';
      from = m.start;
    }
  }

  static final RegExp _wordGroup = RegExp(
      r'\\(sqrt|underline|uwave|uline|overline|mathbf|mathrm|mathit|boxed|vec|bar)\s*\{([^{}\\$]*[\u0980-\u09FF][^{}\\$]*)\}');

  /// `\underline{শব্দ}`: which word it is matters, so it is set in bold.
  static String _wordGroups(String text) {
    if (!_bangla.hasMatch(text)) return text;
    String plain(Match m) =>
        m.group(1) == 'sqrt' ? '√(${m.group(2)})' : m.group(2)!;
    String bold(Match m) =>
        RegExp('^u').hasMatch(m.group(1)!) && m.group(2)!.trim().isNotEmpty
            ? '**${m.group(2)!.trim()}**'
            : plain(m);
    final whole = RegExp('(?:\\\$|\\\\\\()\\s*${_wordGroup.pattern}\\s*'
        '(?:\\\$|\\\\\\))');
    return outside(text.replaceAllMapped(whole, bold),
            (s) => s.replaceAllMapped(_wordGroup, bold))
        .replaceAllMapped(_wordGroup, plain);
  }

  static final RegExp _arrow = RegExp(r'\\x(right|left|leftright)arrow\s*');

  /// `A \xrightarrow{\text{শুষ্ক ইথার}} B` becomes "A —(শুষ্ক ইথার)→ B". And a
  /// formula with Bangla in it gets dollar signs, which is where the
  /// sanitizer takes the words out.
  static String _wordArrows(String text) => !_bangla.hasMatch(text)
      ? text
      : text.replaceAllMapped(
          RegExp(r'(?<![\\$])\$([^$\n]+?)(?<!\\)\$|\\\((.+?)\\\)'), (f) {
          final tex = (f.group(1) ?? f.group(2))!;
          if (!_bangla.hasMatch(tex)) return f.group(0)!;
          final out = StringBuffer();
          void formula(String s) {
            if (s.trim().isNotEmpty) out.write('\$${s.trim()}\$');
          }

          var from = 0;
          for (final m in _arrow.allMatches(tex)) {
            if (m.start < from) continue;
            var end = m.end;
            final says = <String>[];
            if (end < tex.length && tex[end] == '[') {
              final to = _group(tex, end, '[', ']');
              if (to < 0) continue;
              says.add(_words(tex.substring(end + 1, to - 1)));
              end = to;
            }
            if (end < tex.length && tex[end] == '{') {
              final to = _group(tex, end);
              if (to < 0) continue;
              says.insert(0, _words(tex.substring(end + 1, to - 1)));
              end = to;
            }
            if (!says.any(_bangla.hasMatch)) continue;
            formula(tex.substring(from, m.start));
            final what = says.where((s) => s.isNotEmpty).join(', ');
            out.write(switch (m.group(1)) {
              'left' => ' ←($what)— ',
              'right' => ' —($what)→ ',
              _ => ' ←($what)→ ',
            });
            from = end;
          }
          formula(tex.substring(from));
          return out.toString();
        });

  static final RegExp _wordTable = RegExp(
      r'(?:(\$\$|\$|\\\[|\\\()([^$\u0980-\u09FF]*?))?\s*\\begin\{(array|aligned|matrix|cases|gathered)\}(?:\s*\{[^{}]*\})?'
      r'((?:(?!\\begin|\\end)[\s\S])*)\\end\{\3\}(?:([^$\u0980-\u09FF]*?)(\$\$|\$|\\\]|\\\)))?');

  /// A table with sentences in it: one line for each row.
  static String _wordTables(String text) =>
      text.replaceAllMapped(_wordTable, (m) {
        final body = m.group(4)!;
        if (!_bangla.hasMatch(body) ||
            (m.group(1) == null) != (m.group(6) == null)) {
          return m.group(0)!;
        }
        final between = m.group(3) == 'array' || m.group(3) == 'matrix';
        final rows = [
          for (final r in body
              .replaceAll(r'\hline', ' ')
              .split(RegExp(r'\\\\(?:\s*\[[^\]]*\])?|\n')))
            [
              for (final cell in r.split(RegExp(r'(?<!\\)&')))
                if (_words(cell).isNotEmpty) _words(cell)
            ].join(between ? '  |  ' : ' ')
        ];
        // "f(x) =" before the cases stays a formula.
        String beside(String? s) =>
            (s ?? '').trim().isEmpty ? '' : '\$${s!.trim()}\$';
        return '${beside(m.group(2))}\n'
            '${rows.where((r) => r.isNotEmpty).join('\n')}\n'
            '${beside(m.group(5))}';
      });

  // ---- matrices ----

  static final RegExp _matrix = RegExp(
      r'\\begin\{((?:[bpvBV]|small)?matrix|array|cases)\}(\s*\{[^{}]*\})?([\s\S]*?)\\end\{\1\}');
  static final RegExp _rowEnd = RegExp(r'\\\\(?:\s*\[[^\]]*\])?|\n');
  static final RegExp _bangla = RegExp(r'[\u0980-\u09FF]');

  static String _matrices(String text) => text.replaceAllMapped(_matrix, (m) {
        final name = m.group(1)!;
        final spec = (m.group(2) ?? '').trim();
        final body = m
            .group(3)!
            .replaceAll(r'\hline', ' ')
            // "\text {" would fall apart at its space.
            .replaceAllMapped(
                RegExp(r'(\\[A-Za-z]+)\s+\{'), (c) => '${c.group(1)}{');
        final rows = [
          for (final r in body.split(_rowEnd))
            if (r.trim().isNotEmpty) r.trim()
        ];
        if (rows.isEmpty) return m.group(0)!;
        var lines = rows;
        if (name.toLowerCase() == 'vmatrix' &&
            rows.length == 1 &&
            !rows.first.contains('&')) {
          final all = _cells(rows.first);
          final side = {4: 2, 9: 3, 16: 4}[all.length];
          if (side != null) {
            final square = [
              for (var i = 0; i < all.length; i += side)
                all.sublist(i, i + side).join(' & ')
            ];
            return '\\begin{$name}${square.join(r' \\ ')}\\end{$name}';
          }
        }
        final sentences = body.contains(r'\text') || _bangla.hasMatch(body);
        if (name != 'cases' &&
            !sentences &&
            !rows.any((r) => r.contains('&'))) {
          final cells = [for (final r in rows) _cells(r)];
          final columns = cells.first.length;
          final wanted = RegExp('[lcr]').allMatches(spec).length;
          if (wanted == 1) {
            return '\\begin{$name}$spec${rows.join(r' \\ ')}\\end{$name}';
          }
          final fits = cells.every((c) => c.length == columns) &&
              (wanted == 0 || wanted == columns);
          // Not sure where the columns are: keep the numbers apart, so that
          // "7 -6" never reads as a subtraction.
          lines = [for (final c in cells) c.join(fits ? ' & ' : r' \quad ')];
        }
        return '\\begin{$name}$spec${lines.join(r' \\ ')}\\end{$name}';
      });

  static const _joins = {
    '+',
    '-',
    '−',
    '=',
    '×',
    '*',
    '/',
    r'\times',
    r'\cdot'
  };

  /// "K - 2 4" has two cells, "-1 2 k" has three.
  static List<String> _cells(String row) {
    final parts = <String>[];
    var depth = 0;
    final part = StringBuffer();
    void close() {
      if (part.isNotEmpty) parts.add(part.toString());
      part.clear();
    }

    for (var i = 0; i < row.length; i++) {
      final c = row[i];
      if ('{(['.contains(c)) depth++;
      if ('})]'.contains(c) && depth > 0) depth--;
      if (depth == 0 && c.trim().isEmpty) {
        close();
      } else {
        part.write(c);
      }
    }
    close();
    final cells = <String>[];
    var join = false;
    for (final p in parts) {
      if (_joins.contains(p) && cells.isNotEmpty) {
        cells.last = '${cells.last} $p';
        join = true;
      } else if (join) {
        cells.last = '${cells.last} $p';
        join = false;
      } else {
        cells.add(p);
      }
    }
    return cells;
  }

  static final RegExp _edge =
      RegExp(r'\\(begin|end)\{([A-Za-z*]+)\}(?:\s*\{[lcrp|\s]*\})?');

  /// A `\begin` whose `\end` was cut off, or the other way round, can't be
  /// drawn. Without them the rest still reads as numbers and words.
  static String _orphans(String text) {
    final open = <RegExpMatch>[];
    final drop = <(int, int)>[];
    for (final m in _edge.allMatches(text)) {
      if (m.group(1) == 'begin') {
        open.add(m);
      } else if (open.isNotEmpty && open.last.group(2) == m.group(2)) {
        open.removeLast();
      } else {
        drop.add((m.start, m.start + '\\end{${m.group(2)}}'.length));
      }
    }
    drop.addAll([for (final m in open) (m.start, m.end)]);
    if (drop.isEmpty) return text;
    drop.sort((a, b) => a.$1 - b.$1);
    final out = StringBuffer();
    var at = 0;
    for (final (start, end) in drop) {
      out.write(text.substring(at, start));
      at = end;
    }
    out.write(text.substring(at));
    final rest = out
        .toString()
        .replaceAll(RegExp(r'\\hline|\\\\(?:\s*\[[^\]]*\])?'), '\n')
        .replaceAll(RegExp(r'(?<!\\)&'), ' ')
        .replaceAll(RegExp(r'\n\s*\n+'), '\n')
        .trim();
    // The marks may have lost what they were for.
    return RegExp(r'(?<!\\)\$').allMatches(rest).length == 1
        ? rest.replaceAll(RegExp(r'(?<!\\)\$'), '')
        : rest;
  }

  /// `$...$` ends at a line break, so a long formula is put on one line.
  static String _oneLine(String text) => text.replaceAllMapped(
      RegExp(r'(?<!\\)\$([^$]*\n[^$]*)(?<!\\)\$'),
      (m) => _command.hasMatch(m.group(1)!) && !_bangla.hasMatch(m.group(1)!)
          ? '\$${m.group(1)!.replaceAll(RegExp(r'\s*\n\s*'), ' ').trim()}\$'
          : m.group(0)!);

  // ---- what is not a formula ----

  static const _signs = {
    'textless': '<',
    'textgreater': '>',
    'textbullet': '•',
    'textdegree': '°',
    'textequals': '=',
    'textquotedblleft': '“',
    'textquotedblright': '”',
    'textquoteleft': '‘',
    'textquoteright': '’',
    'textperiodcentered': '·',
    'textasciicircum': '^',
    'textasciitilde': '~',
    'textendash': '–',
    'textemdash': '—',
    'hfill': ' ',
    'centering': '',
    'noindent': '',
    'newline': '\n',
    'par': '\n',
  };
  static const _up = {
    '0': '⁰', '1': '¹', '2': '²', '3': '³', '4': '⁴', '5': '⁵', '6': '⁶', //
    '7': '⁷', '8': '⁸', '9': '⁹', '+': '⁺', '-': '⁻', '−': '⁻', 'n': 'ⁿ',
  };
  static const _down = {
    '0': '₀', '1': '₁', '2': '₂', '3': '₃', '4': '₄', '5': '₅', '6': '₆', //
    '7': '₇', '8': '₈', '9': '₉', '+': '₊', '-': '₋', '−': '₋',
  };

  static String _raised(String what, {required bool up}) {
    final table = up ? _up : _down;
    final chars = what.trim().split('');
    return chars.isNotEmpty && chars.every(table.containsKey)
        ? chars.map((c) => table[c]).join()
        : '\$${up ? '^' : '_'}{\\text{${what.trim()}}}\$';
  }

  static final RegExp _script = RegExp(
      r'(?<=[\w)\]>½¼¾\u0370-\u03FF\u0980-\u09FF])\s?<(sup|sub)>([^<>$\\]{1,24})</\1>',
      caseSensitive: false);
  static final RegExp _aboutTags =
      RegExp(r'html|ট্যাগ|\btags?\b|এইচটিএমএল', caseSensitive: false);

  /// `10<sup>-4</sup>`, and the line breaks of the page a question came from.
  /// A tag that stands alone is an answer, and a text about HTML is left alone.
  static String _tags(String text) {
    if (!text.contains('<') || _aboutTags.hasMatch(text)) return text;
    final out = text.replaceAllMapped(_script,
        (m) => _raised(m.group(2)!, up: m.group(1)!.toLowerCase() == 'sup'));
    final rest = out.replaceAll(RegExp('<[^<>]*>'), '');
    if (RegExp(r'[\w\u0980-\u09FF]{2}').allMatches(rest).length < 2) return out;
    return out
        .replaceAllMapped(
            RegExp(r'<u>([^<>$\\]{1,80})</u>'),
            (m) => _bangla.hasMatch(m.group(1)!)
                ? '**${m.group(1)!.trim()}**'
                : '\$\\underline{\\text{${m.group(1)}}}\$')
        .replaceAllMapped(
            RegExp(r'<(i|b|em|strong)>([^<>]{1,60})</\1>'), (m) => m.group(2)!)
        .replaceAll(RegExp(r'\s*<br\s*/?>\s*$', caseSensitive: false), '')
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n');
  }

  static final RegExp _sheet = RegExp(
      r'\\begin\{(tabularx?)\}(?:\s*\{[^{}]*\}){0,2}([\s\S]*?)\\end\{\1\}');

  /// A printed table: one line for each row.
  static String _sheets(String text) {
    if (!text.contains(r'\begin{tabular')) return text;
    String rows(String s) => s.replaceAllMapped(_sheet, (m) {
          final lines = m
              .group(2)!
              .replaceAll(
                  RegExp(
                      r'\\(?:hline|centering|toprule|midrule|bottomrule)(?![A-Za-z])|\\cline\s*\{[^{}]*\}'),
                  ' ')
              .split(RegExp(r'\\\\(?:\s*\[[^\]]*\])?'))
              .where((r) => r.trim().isNotEmpty)
              .map((r) => r
                  .split(RegExp(r'(?<!\\)&'))
                  .map((c) => c.trim())
                  .join('  |  '));
          return '\n${lines.join('\n')}\n';
        });
    // Between marks it is no formula either.
    return outside(
        text.replaceAllMapped(
            _marked,
            (m) => !m.group(0)!.contains(r'\begin{tabular')
                ? m.group(0)!
                : rows(m.group(0)!.replaceAll(
                    RegExp(r'^(?:\$\$?|\\\(|\\\[)|(?:\$\$?|\\\)|\\\])$'), ''))),
        rows);
  }

  /// Pictures can't be shown from their code.
  static String _drawings(String text) => _sheets(text)
      .replaceAllMapped(
          RegExp(r'\\multicolumn\s*\{[^{}]*\}\s*\{[^{}]*\}\s*\{([^{}]*)\}?'),
          (m) => m.group(1)!)
      .replaceAll(
          RegExp(
              r'\\begin\{(tikzpicture|circuitikz|figure|axis)\}[\s\S]*?\\end\{\1\}'),
          ' ')
      .replaceAll(
          RegExp(
              r'\\(?:begin|end)\{(?:itemize|enumerate|document|center|flushleft|table)\}(?:\[[a-zA-Z!]*\])?'
              r'|\\(?:includegraphics|documentclass|usepackage|geometry|caption|label)\s*(?:\[[^\]]*\])?\s*\{[^{}]*\}'),
          ' ');

  static String _plainMarkup(String text) => text
      .replaceAll(RegExp(r'\\AA(?![A-Za-z])\s?'), 'Å')
      .replaceAllMapped(
          RegExp(r'\\textcircled\s*\{([^{}]*)\}'), (m) => '(${m.group(1)})')
      // A line break that was written out as two characters.
      .replaceAll(RegExp(r'\\r\\n|\\n(?![a-z])'), '\n')
      .replaceAll(RegExp(r'\\[rt](?![A-Za-z])'), ' ')
      .replaceAll(RegExp(r'\\hline\s?'), '')
      .replaceAll(RegExp(r'\\item\s*'), '\n• ')
      .replaceAllMapped(RegExp(r'\\text(super|sub)script\s*\{([^{}]*)\}'),
          (m) => _raised(m.group(2)!, up: m.group(1) == 'super'))
      .replaceAllMapped(
          RegExp(
              r'\\(text[a-z]+|hfill|centering|noindent|newline|par)(?![A-Za-z])(\{\})?\s?'),
          (m) => _signs[m.group(1)] ?? m.group(0)!)
      .replaceAll(RegExp(r'\\(?:h|v)space\*?\s*\{[^{}]*\}'), ' ')
      // A blank to fill in.
      .replaceAll(
          RegExp(r'\\underline\s*\{(?:[_\s.]|\\q?quad)*\}'), ' ________ ')
      // "\text{(a) H_{2}S}" is a formula with a word in it.
      .replaceAllMapped(
          RegExp(
              r'\\text\s*\{((?:[^{}]|\{[^{}]*\})*[_^](?:[^{}]|\{[^{}]*\})*)\}'),
          (m) => m.group(1)!);

  static final RegExp _dollars =
      RegExp(r'(?<![\\$])\$([^$\n]+?)(?<!\\)\$(?!\$)');

  /// `$A^2} - 5I$`: a brace or a `\left` without its partner. What still can't
  /// be drawn becomes text that can be read.
  static String repair(String text) =>
      !_command.hasMatch(text) && !text.contains(RegExp('[{}]'))
          ? text
          : text.replaceAllMapped(_dollars, (m) {
              final tex = m.group(1)!;
              int count(String name) =>
                  RegExp('\\\\$name(?![A-Za-z])').allMatches(tex).length;
              final open = RegExp(r'(?<!\\)\{').allMatches(tex).length;
              final close = RegExp(r'(?<!\\)\}').allMatches(tex).length;
              if (open == close &&
                  _balanced(tex) == tex &&
                  count('left') == count('right')) {
                return m.group(0)!;
              }
              final fixed = _balanced(tex)
                  .replaceAll(RegExp(r'\\(?:left|right)(?![A-Za-z])\.?'), '')
                  .trim();
              if (fixed.isEmpty) return '';
              return _draws(fixed)
                  ? '\$$fixed\$'
                  : LatexSanitizer.readableMathFallback(fixed);
            });

  static final RegExp _boldCommand =
      RegExp(r'\\(?:textbf|textit|emph|textrm|textnormal|textsf|texttt)\s*\{');

  /// Words in bold or italics are words, also with a formula among them.
  static String _bold(String text) {
    var out = text;
    var from = 0;
    while (true) {
      RegExpMatch? next;
      for (final m in _boldCommand.allMatches(out, from)) {
        final inside = _marked
            .allMatches(out)
            .any((f) => f.start < m.start && f.end > m.start);
        if (!inside) {
          next = m;
          break;
        }
      }
      if (next == null) return out;
      final end = _group(out, next.end - 1);
      final inner =
          end < 0 ? out.substring(next.end) : out.substring(next.end, end - 1);
      out = out.substring(0, next.start) +
          inner +
          (end < 0 ? '' : out.substring(end));
      from = next.start;
    }
  }

  // ---- text with formulas in it ----

  static String _segment(String s) {
    if (!_command.hasMatch(s)) return s;
    // One mark or brace without its partner is of no use.
    final tokens = _read(_balanced(s.replaceAll(RegExp(r'(?<!\\)\$'), '')));
    final out = StringBuffer();
    var i = 0;
    while (i < tokens.length) {
      if (tokens[i].kind == _Kind.words) {
        out.write(tokens[i++].raw);
        continue;
      }
      var j = i;
      while (j < tokens.length && tokens[j].kind != _Kind.words) {
        j++;
      }
      out.write(_run(tokens.sublist(i, j), afterWords: i > 0));
      i = j;
    }
    return out.toString();
  }

  static String _balanced(String s) {
    final open = <int>[];
    final drop = <int>{};
    for (var i = 0; i < s.length; i++) {
      if (s[i] == '\\') {
        i++;
      } else if (s[i] == '{') {
        open.add(i);
      } else if (s[i] == '}') {
        open.isEmpty ? drop.add(i) : open.removeLast();
      }
    }
    // An open brace after a command goes with it, see [_readCommand].
    drop.addAll(open
        .where((i) => !RegExp(r'\\[A-Za-z]+\s*$').hasMatch(s.substring(0, i))));
    if (drop.isEmpty) return s;
    return [
      for (var i = 0; i < s.length; i++)
        if (!drop.contains(i)) s[i]
    ].join();
  }

  /// Between two words: one formula, or a few with commas between them.
  static String _run(List<_Token> run, {required bool afterWords}) {
    final out = StringBuffer();
    var depth = 0;
    var from = 0;
    var after = afterWords;
    for (var i = 0; i < run.length; i++) {
      if (run[i].kind == _Kind.open) depth++;
      if (run[i].kind == _Kind.close && depth > 0) depth--;
      final ends = run[i].kind == _Kind.lineEnd ||
          run[i].kind == _Kind.stop &&
              depth == 0 &&
              (i + 1 == run.length || run[i + 1].kind == _Kind.space);
      if (!ends) continue;
      out
        ..write(_formula(run.sublist(from, i), afterWords: after))
        ..write(run[i].raw);
      from = i + 1;
      after = false;
      depth = 0;
    }
    out.write(_formula(run.sublist(from), afterWords: after));
    return out.toString();
  }

  static final RegExp _nameEnd = RegExp(r'\\[A-Za-z]+$');
  static final RegExp _letterStart = RegExp('^[A-Za-z]');

  static String _formula(List<_Token> t, {required bool afterWords}) {
    String plain(Iterable<_Token> x) =>
        x.map((e) => e.kind == _Kind.gap ? ' ' : e.raw).join();
    bool loose(_Token x) =>
        x.kind == _Kind.space || x.kind == _Kind.gap || x.kind == _Kind.stop;
    // "... dx = ?" and "= \frac{1}{2}": the sign belongs to the sentence.
    bool sign(_Token x, String but) =>
        x.kind == _Kind.sign && !but.contains(x.raw);
    var a = 0;
    var b = t.length;
    var changed = true;
    while (changed && a < b) {
      changed = true;
      if (loose(t[a]) || sign(t[a], '+-−|!±')) {
        a++;
      } else if (loose(t[b - 1]) || sign(t[b - 1], '|!')) {
        b--;
      } else if (afterWords &&
          t[a].raw == 'a' &&
          a + 2 < b &&
          t[a + 1].kind == _Kind.space &&
          t[a + 2].kind != _Kind.sign) {
        // "is a \frac{1}{2}": the article.
        a++;
      } else {
        // A bracket whose partner is among the words.
        final opens = <int>[];
        int? closes;
        for (var i = a; i < b; i++) {
          if (t[i].kind == _Kind.open) opens.add(i);
          if (t[i].kind == _Kind.close) {
            opens.isEmpty ? closes ??= i : opens.removeLast();
          }
        }
        if (closes == a || opens.contains(a)) {
          a++;
        } else if (closes == b - 1 || opens.contains(b - 1)) {
          b--;
        } else {
          changed = false;
        }
      }
    }
    if (!t.sublist(a, b).any((x) => x.kind == _Kind.strong)) return plain(t);
    final joined = StringBuffer();
    var last = '';
    for (final x in t.sublist(a, b)) {
      // Nothing may run into the letters of a command: "\times 2x", "\pi r".
      if (_nameEnd.hasMatch(last) && _letterStart.hasMatch(x.tex)) {
        joined.write(' ');
      }
      joined.write(x.tex);
      if (x.tex.isNotEmpty) last = x.tex;
    }
    var tex = joined.toString();
    if (RegExp(r'\\left(?![A-Za-z])').allMatches(tex).length !=
        RegExp(r'\\right(?![A-Za-z])').allMatches(tex).length) {
      tex = tex.replaceAll(RegExp(r'\\(?:left|right)(?![A-Za-z])\.?'), '');
    }
    tex = tex.trim();
    final draws = _draws(tex);
    if (!draws && !plain(t.sublist(a, b)).contains(RegExp(r'[\\{}]'))) {
      return plain(t);
    }
    return '${plain(t.take(a))}'
        '${draws ? '\$$tex\$' : LatexSanitizer.readableMathFallback(tex)}'
        '${plain(t.skip(b))}';
  }

  static const _functions = {
    'sin', 'cos', 'tan', 'cot', 'sec', 'csc', 'log', 'ln', 'lim', 'max', //
    'min', 'exp', 'det', 'gcd', 'sinh', 'cosh', 'tanh',
  };
  static const _small = {
    'a', 'am', 'an', 'as', 'at', 'be', 'by', 'do', 'go', 'he', 'if', 'in', //
    'is', 'it', 'me', 'my', 'no', 'of', 'on', 'or', 'so', 'to', 'up', 'us',
    'we', 'vs', 'ii', 'iv', 'vi',
  };

  /// Three letters are a word, unless they are one of these or a unit.
  static const _products = {'abc', 'xyz', 'pqr', 'mgh', 'lmn', 'uvw', 'nrt'};
  static const _units = {
    'm', 's', 'g', 'n', 'j', 'k', 'v', 'w', 'c', 'f', 'h', 't', 'l', //
    'cm', 'mm', 'km', 'nm', 'kg', 'mg', 'ms', 'hz', 'kj', 'ev', 'mev', 'kev',
    'gev', 'kv', 'mv', 'ma', 'kw', 'mw', 'pa', 'kpa', 'atm', 'mol', 'min', 'hr',
    'ml', 'dl', 'cc', 'amu', 'khz', 'mhz', 'ghz', 'cal', 'erg', 'rad', 'rpm',
    'ppm', 'bar',
  };
  static const _greek = {
    'α': r'\alpha ', 'β': r'\beta ', 'γ': r'\gamma ', 'δ': r'\delta ', //
    'ε': r'\varepsilon ', 'η': r'\eta ', 'θ': r'\theta ', 'λ': r'\lambda ',
    'μ': r'\mu ', 'µ': r'\mu ', 'ν': r'\nu ', 'π': r'\pi ', 'ρ': r'\rho ',
    'σ': r'\sigma ', 'τ': r'\tau ', 'φ': r'\varphi ', 'ϕ': r'\phi ',
    'χ': r'\chi ', 'ψ': r'\psi ', 'ω': r'\omega ', 'Δ': r'\Delta ',
    'Γ': r'\Gamma ', 'Λ': r'\Lambda ', 'Σ': r'\Sigma ', 'Φ': r'\Phi ',
    'Ψ': r'\Psi ', 'Ω': r'\Omega ', '∞': r'\infty ', '°': r'^{\circ}',
    '∫': r'\int ', '∑': r'\sum ', '∏': r'\prod ', //
    '∠': r'\angle ', '√': r'\surd ', '∅': r'\emptyset ', '∂': r'\partial ',
  };
  static const _operators = {
    '×': r'\times ', '÷': r'\div ', '±': r'\pm ', '∓': r'\mp ', //
    '≤': r'\le ', '≥': r'\ge ', '≠': r'\ne ', '≈': r'\approx ',
    '≡': r'\equiv ', '∝': r'\propto ', '→': r'\to ', '←': r'\leftarrow ',
    '⇒': r'\Rightarrow ', '⇌': r'\rightleftharpoons ', '·': r'\cdot ',
    '∈': r'\in ', '∉': r'\notin ', '∩': r'\cap ', '∪': r'\cup ',
    '⊂': r'\subset ', '⊆': r'\subseteq ', '−': '-', '–': '-',
    '∴': r'\therefore ',
  };

  static final RegExp _name = RegExp(r'\\([A-Za-z]+)\*?');
  static final RegExp _begin = RegExp(r'\\begin\{([A-Za-z*]+)\}');
  static final RegExp _delimiter =
      RegExp(r'\s*(?:\\[{}|]|\\[A-Za-z]+|[^\sA-Za-z0-9])');
  static final RegExp _number = RegExp(r'\d+(?:[.,]\d+)*');
  static final RegExp _bnNumber = RegExp(r'[০-৯]+(?:[.,][০-৯]+)*');
  static final RegExp _letters = RegExp(r'[A-Za-z]+');
  static final RegExp _chemical =
      RegExp(r'(?:[A-Z][a-z]?\d*){2,}(?![a-z])|[A-Z][a-z]?\d+(?![a-z\d])');
  static final RegExp _power =
      RegExp(r"([\^_])\s*([+\-−]?(?:\d+|[A-Za-z])|[+\-−](?![\w\\{])|[*'°])");

  /// "K_sp", but not the two letters of "x_iy_i".
  static final RegExp _label = RegExp(r'_([a-z]{2,4})(?![A-Za-z_^])');

  /// "sinx" is what many people write for "sin x".
  static final RegExp _joined =
      RegExp(r'^(sin|cos|tan|cot|sec|cosec|ln|log)([xytA-Cα-ω])$');

  /// Commands that need something in braces, also after a space.
  static final RegExp _takes = RegExp(
      r'^(?:[dt]?frac|sqrt|text\w*|math\w+|vec|hat|bar|dot|ddot|tilde|over\w+|under\w+|binom|operatorname|boxed|fbox|ce|wide\w+|stackrel|x\w*arrow|phantom|cancel|substack)$');

  /// Where the group that starts at [i] ends, or -1.
  static int _group(String s, int i, [String open = '{', String close = '}']) {
    var depth = 0;
    for (var k = i; k < s.length; k++) {
      if (s[k] == '\\') {
        k++;
      } else if (s[k] == open) {
        depth++;
      } else if (s[k] == close && --depth == 0) {
        return k + 1;
      }
    }
    return -1;
  }

  static List<_Token> _read(String s) {
    final out = <_Token>[];
    void add(_Kind kind, String raw, [String? tex]) =>
        out.add(_Token(kind, raw, tex ?? raw));
    var i = 0;
    while (i < s.length) {
      final c = s[i];
      if (c == '\\') {
        i = _readCommand(s, i, add);
      } else if (c == '\n') {
        add(_Kind.lineEnd, c);
        i++;
      } else if (c.trim().isEmpty) {
        var j = i;
        while (j < s.length && s[j] != '\n' && s[j].trim().isEmpty) {
          j++;
        }
        add(_Kind.space, s.substring(i, j), ' ');
        i = j;
      } else if (c == '^' || c == '_') {
        i = _readScript(s, i, out, add);
      } else if (_number.matchAsPrefix(s, i) case final m?) {
        add(_Kind.neutral, m.group(0)!);
        i = m.end;
      } else if (_bnNumber.matchAsPrefix(s, i) case final m?) {
        add(
            _Kind.neutral,
            m.group(0)!,
            m.group(0)!.replaceAllMapped(RegExp('[০-৯]'),
                (d) => '${d.group(0)!.codeUnitAt(0) - 0x09E6}'));
        i = m.end;
      } else if (_letters.hasMatch(c)) {
        i = _readLetters(s, i, out, add);
      } else if (_greek[c] case final tex?) {
        add(_Kind.neutral, c, tex);
        i++;
      } else if (_operators[c] case final tex?) {
        add(_Kind.sign, c, tex);
        i++;
      } else if (c == '|' && i > 1 && s.startsWith('  |  ', i - 2)) {
        add(_Kind.words, c); // between two cells of a table
        i++;
      } else if ('+-*/=<>|!'.contains(c)) {
        add(_Kind.sign, c);
        i++;
      } else if (c == "'" && out.isNotEmpty && out.last.kind == _Kind.neutral) {
        add(_Kind.neutral, c);
        i++;
      } else if ('(['.contains(c)) {
        add(_Kind.open, c);
        i++;
      } else if (')]'.contains(c)) {
        add(_Kind.close, c);
        i++;
      } else if (c == '{') {
        final end = _group(s, i);
        // `{x}^{2}` is a group; `{1, 2}` is a set.
        if (end > 0 && end < s.length && '^_'.contains(s[end])) {
          add(_Kind.neutral, s.substring(i, end));
          i = end;
        } else {
          add(_Kind.open, c, r'\{');
          i++;
        }
      } else if (c == '}') {
        add(_Kind.close, c, r'\}');
        i++;
      } else if (_up.containsValue(c) || _down.containsValue(c)) {
        final up = _up.containsValue(c);
        final table = up ? _up : _down;
        var j = i;
        final digits = StringBuffer();
        while (j < s.length && table.containsValue(s[j])) {
          digits.write(table.entries.firstWhere((e) => e.value == s[j]).key);
          j++;
        }
        add(_Kind.neutral, s.substring(i, j), '${up ? '^' : '_'}{$digits}');
        i = j;
      } else if (',.:;?'.contains(c)) {
        add(_Kind.stop, c);
        i++;
      } else if ('%&#'.contains(c)) {
        add(_Kind.neutral, c, '\\$c');
        i++;
      } else if (c == '~') {
        add(_Kind.space, ' ', ' ');
        i++;
      } else {
        add(_Kind.words, c);
        i++;
      }
    }
    return out;
  }

  static int _readCommand(
      String s, int i, void Function(_Kind, String, [String?]) add) {
    if (_begin.matchAsPrefix(s, i) case final m?) {
      final mark = '\\end{${m.group(1)}}';
      final end = s.indexOf(mark, m.end);
      if (end >= 0) {
        final all = s.substring(i, end + mark.length);
        add(_Kind.strong, all, all.replaceAll('\n', ' '));
        return end + mark.length;
      }
    }
    final m = _name.matchAsPrefix(s, i);
    if (m == null) {
      // "\," and "\%" and a lone backslash
      final two = s.substring(i, (i + 2).clamp(0, s.length));
      if (two.length < 2 || two[1].trim().isEmpty) {
        add(_Kind.space, ' ', ' ');
        return i + 1;
      }
      switch (two[1]) {
        case '\\':
          add(_Kind.lineEnd, '\n');
        case '%' || '&' || '#' || '_':
          add(_Kind.neutral, two[1], two);
        case '\$':
          add(_Kind.words, two);
        case '{':
          add(_Kind.open, '{', two);
        case '}':
          add(_Kind.close, '}', two);
        case "'":
          add(_Kind.neutral, "'");
        case '|':
          add(_Kind.sign, two);
        case ',' || ';' || ':' || '!' || ' ':
          add(_Kind.gap, two);
        default:
          add(_Kind.words, two[1]);
      }
      return i + 2;
    }
    final name = m.group(1)!;
    if (RegExp(r'^[A-Z]$').hasMatch(name) &&
        i > 0 &&
        RegExp(r"[A-Z)\s']").hasMatch(s[i - 1])) {
      add(_Kind.strong, m.group(0)!, '\\setminus $name');
      return m.end;
    }
    if (name == 'quad' || name == 'qquad') {
      add(_Kind.gap, m.group(0)!);
      return m.end;
    }
    if (name == 'left' || name == 'right') {
      final d = _delimiter.matchAsPrefix(s, m.end);
      if (d == null) return m.end;
      final mark = d.group(0)!.trim();
      add(
          name == 'left' ? _Kind.open : _Kind.close,
          mark == '.' ? '' : mark.replaceFirst(RegExp(r'^\\(?=[{}|])'), ''),
          s.substring(i, d.end));
      return d.end;
    }
    var j = m.end;
    final takes = _takes.hasMatch(name);
    while (true) {
      var k = j;
      if (takes) {
        while (k < s.length && (s[k] == ' ' || s[k] == '\n')) {
          k++;
        }
      }
      if (k < s.length && s[k] == '[' && RegExp('sqrt|arrow').hasMatch(name)) {
        final end = _group(s, k, '[', ']');
        if (end < 0) break;
        j = end;
      } else if (k < s.length && s[k] == '{') {
        final end = _group(s, k);
        // The braces were never closed: without them the command means nothing.
        if (end < 0) return k + 1;
        j = end;
      } else {
        break;
      }
    }
    var all = s.substring(i, j);
    if (takes && j == m.end && RegExp('^(?:text|math)').hasMatch(name)) {
      return j; // "\text" with nothing in it
    }
    // Words inside a formula keep their spaces.
    all = all.replaceAllMapped(
        RegExp(
            r'\\(underline|mathbf|mathit|boxed|fbox)\s*\{([^{}\\$]*[A-Za-z]{2}[^{}\\$]*)\}'),
        (w) => '\\${w.group(1)}{\\text{${w.group(2)}}}');
    add(_Kind.strong, s.substring(i, j), all);
    return j;
  }

  static int _readScript(String s, int i, List<_Token> out,
      void Function(_Kind, String, [String?]) add) {
    if (s.startsWith('__', i)) {
      var j = i;
      while (j < s.length && s[j] == '_') {
        j++;
      }
      add(_Kind.words, s.substring(i, j));
      return j;
    }
    if (out.isNotEmpty &&
        out.last.kind == _Kind.words &&
        RegExp(r'^[A-Za-z]{3,}$').hasMatch(out.last.raw) &&
        s.startsWith('{', i + 1)) {
      final word = out.removeLast().raw;
      add(_Kind.neutral, word,
          '${out.isNotEmpty && out.last.kind == _Kind.space ? r'\ ' : ''}\\text{$word}');
    }
    final base = out.isNotEmpty &&
        !const {_Kind.words, _Kind.space, _Kind.lineEnd, _Kind.stop}
            .contains(out.last.kind);
    if (!base && s[i] == '_') {
      add(_Kind.words, s[i]);
      return i + 1;
    }
    var k = i + 1;
    while (k < s.length && s[k] == ' ') {
      k++;
    }
    if (k < s.length && s[k] == '{') {
      final end = _group(s, k);
      if (end > 0) {
        add(_Kind.strong, s.substring(i, end), '${s[i]}${s.substring(k, end)}');
        return end;
      }
    }
    if (k < s.length && _name.matchAsPrefix(s, k) != null) {
      final inner = <String>[];
      final end = _readCommand(
          s, k, (kind, raw, [tex]) => inner.add((tex ?? raw).trim()));
      add(_Kind.strong, s.substring(i, end), '${s[i]}{${inner.join()}}');
      return end;
    }
    if (s[i] == '^' && s.startsWith('(', k)) {
      final end = _group(s, k, '(', ')');
      final inner = end < 0 ? null : _read(s.substring(k + 1, end - 1));
      if (inner != null &&
          inner.isNotEmpty &&
          !inner.any((x) => x.kind == _Kind.words)) {
        add(_Kind.strong, s.substring(i, end),
            '^{${inner.map((x) => x.tex).join().trim()}}');
        return end;
      }
    }
    if (_label.matchAsPrefix(s, i) case final m?) {
      add(_Kind.strong, m.group(0)!, '_{\\text{${m.group(1)}}}');
      return m.end;
    }
    final m = _power.matchAsPrefix(s, i);
    if (m == null) {
      add(_Kind.words, s[i]);
      return i + 1;
    }
    final what = m.group(2)!.replaceAll('−', '-').replaceAll('°', r'\circ');
    add(_Kind.strong, m.group(0)!, '${m.group(1)}{$what}');
    return m.end;
  }

  static final RegExp _atom = RegExp(r'([A-Z][a-z]?)(?:_?(\d+)|_\{(\d+)\})?');
  static final RegExp _molecule =
      RegExp(r'(?:[A-Z][a-z]?(?:_?\d+|_\{\d+\})?){2,}(?![a-z])');
  static const _elements = {
    'H', 'He', 'Li', 'Be', 'B', 'C', 'N', 'O', 'F', 'Ne', 'Na', 'Mg', 'Al', //
    'Si', 'P', 'S', 'Cl', 'Ar', 'K', 'Ca', 'Sc', 'Ti', 'V', 'Cr', 'Mn', 'Fe',
    'Co', 'Ni', 'Cu', 'Zn', 'As', 'Se', 'Br', 'Kr', 'Ag', 'Cd', 'Sn', 'Sb',
    'I', 'Xe', 'Cs', 'Ba', 'W', 'Pt', 'Au', 'Hg', 'Pb', 'Bi', 'Ra', 'U', 'R',
  };

  /// "17 g NH_3": a space is needed after the unit.
  static bool _afterUnit(List<_Token> out) =>
      out.length > 1 &&
      out.last.kind == _Kind.space &&
      RegExp(r'\\mathrm\{[A-Za-z]+\}$').hasMatch(out[out.length - 2].tex);

  static int _readLetters(String s, int i, List<_Token> out,
      void Function(_Kind, String, [String?]) add) {
    final before = out.isEmpty ? null : out.last.kind;
    final m = _letters.matchAsPrefix(s, i)!;
    final word = m.group(0)!;
    final low = word.toLowerCase();
    // "5 kg", "10^{-3} m", "m/s"
    final numberEnd = RegExp(r'^[^_].*[\d}]$|^[\d}]$');
    final afterNumber = before == _Kind.neutral || before == _Kind.strong
        ? numberEnd.hasMatch(out.last.raw)
        : before == _Kind.space &&
            out.length > 1 &&
            numberEnd.hasMatch(out[out.length - 2].raw);
    final perUnit = out.length > 1 &&
        out.last.raw == '/' &&
        RegExp(r'^(?:\\,)?\\mathrm\{').hasMatch(out[out.length - 2].tex);
    final next = m.end < s.length ? s[m.end] : '';
    // "2t" is two times t, "10^{-3} s" is a time.
    final unit = perUnit ||
        word.length > 1 ||
        'NJKVWCFTAHLM'.contains(word) ||
        'msgl'.contains(word) &&
            !(out.isNotEmpty && RegExp(r'^\d').hasMatch(out.last.raw));
    // "ms^{-1}" is a speed also without a number in front of it.
    final inverse = word.length > 1 &&
        RegExp(r'\^\{?\s*[-−]').matchAsPrefix(s, m.end) != null;
    final follows = before == _Kind.space &&
        out.length > 1 &&
        const {_Kind.neutral, _Kind.strong, _Kind.close}
            .contains(out[out.length - 2].kind);
    if ((afterNumber || perUnit || inverse || _afterUnit(out)) &&
        !RegExp(r'[(_\d]').hasMatch(next) &&
        unit &&
        _units.contains(low)) {
      add(_Kind.neutral, word, '${follows ? r'\,' : ''}\\mathrm{$word}');
      return m.end;
    }
    if (_molecule.matchAsPrefix(s, i) case final m?) {
      final parts = _atom.allMatches(m.group(0)!).toList();
      final counts = [
        for (final a in parts) int.tryParse(a.group(2) ?? a.group(3) ?? '2')
      ];
      if (parts.any((a) => (a.group(2) ?? a.group(3)) != null) &&
          parts.every((a) => _elements.contains(a.group(1))) &&
          counts.every((n) => n! > 1)) {
        final tex = [
          for (final a in parts)
            '${a.group(1)}${(a.group(2) ?? a.group(3)) == null ? '' : '_{${a.group(2) ?? a.group(3)}}'}'
        ].join();
        add(m.group(0)!.contains('_') ? _Kind.strong : _Kind.neutral,
            m.group(0)!, '${_afterUnit(out) ? r'\ ' : ''}\\mathrm{$tex}');
        return m.end;
      }
    }
    if (_chemical.matchAsPrefix(s, i) case final m?) {
      final raw = m.group(0)!;
      final compound = raw.contains(RegExp(r'[a-z\d]'));
      if (compound || raw.length <= 4) {
        add(
            _Kind.neutral,
            raw,
            '${_afterUnit(out) ? r'\ ' : ''}'
            '${compound ? '\\mathrm{${raw.replaceAllMapped(RegExp(r'\d+'), (d) => '_{${d.group(0)}}')}}' : raw}');
        return m.end;
      }
    }
    if (_joined.firstMatch(word) case final m?) {
      final name = m.group(1)!;
      add(
          _Kind.neutral,
          word,
          '${name == 'cosec' ? r'\operatorname{cosec}' : '\\$name'} '
          '${m.group(2)}');
    } else if (_functions.contains(word) || word == 'Lim') {
      add(_Kind.neutral, word, '\\$low ');
    } else if (word == 'cosec') {
      add(_Kind.neutral, word, r'\operatorname{cosec} ');
    } else if (word.length == 1 ||
        word.length == 2 &&
            (!_small.contains(low) ||
                // "\\frac{1}{2}at^{2}" is no "at".
                RegExp('[_^]').hasMatch(next) ||
                before == _Kind.strong ||
                before == _Kind.neutral) ||
        _products.contains(low)) {
      add(_Kind.neutral, word);
    } else {
      add(_Kind.words, word);
    }
    return m.end;
  }
}

enum _Kind {
  strong,
  neutral,
  sign,
  open,
  close,
  stop,
  space,
  gap,
  lineEnd,
  words
}

class _Token {
  final _Kind kind;
  final String raw;
  final String tex;
  const _Token(this.kind, this.raw, this.tex);
}
