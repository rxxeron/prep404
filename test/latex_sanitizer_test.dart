import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/utils/latex_sanitizer.dart';
import 'package:prep404/features/redesign/presentation/widgets/question_text.dart';

void main() {
  test(
      'LatexSanitizer splits Bangla text out of inline math so KaTeX does not fail',
      () {
    const input = r'$ \text{এমন একটি } a \in \mathbb{R}^+ \text{ যা হলো?} $';
    final out = LatexSanitizer.preprocessDocument(input);
    expect(out, contains('এমন একটি'));
    expect(out, contains(r'$a \in \mathbb{R}^+$'));
    expect(out, contains('যা হলো?'));
  });

  test('LatexSanitizer repairs missing opening dollar before raw LaTeX', () {
    const input =
        r'\lim_{{x\to 0}}\frac{x(\cos x + \cos 2x)}{\sin x}$ এর মান কত?';
    final out = LatexSanitizer.preprocessDocument(input);
    expect(out.startsWith(r'$\lim_'), isTrue);
    expect(out, contains('এর মান কত?'));
  });

  test('LatexSanitizer protects currency dollar amounts from math pairing', () {
    const input = r'Kyle bought a $2,000 bond that yields 6% and paid $120.';
    final out = LatexSanitizer.preprocessDocument(input);
    expect(out, contains(r'\$2,000'));
    expect(out, contains(r'\$120'));
  });

  test('LatexSanitizer keeps a list of numbers as one formula', () {
    for (final list in [r'$2, -\frac{1}{6}$', r'$2, 10$', r'$12, 10$']) {
      expect(LatexSanitizer.preprocessDocument(list), list);
    }
    expect(LatexSanitizer.preprocessDocument(r'He paid $2, then $3 more.'),
        r'He paid \$2, then \$3 more.');
  });

  test(
      'LatexSanitizer preserves number-leading LaTeX with Bangla inside delimiters',
      () {
    const input =
        r'$32 ft s^{-1}আদিবেগে ভূমির সাথে30^\circ$ কোণে নিক্ষেপ করলে $16 ft$ হবে।';
    final out = LatexSanitizer.preprocessDocument(input);
    expect(out, contains(r'$32 ft s^{-1}$'));
    expect(out, contains('আদিবেগে ভূমির সাথে'));
    expect(out, contains(r'$30^\circ$'));
    expect(out, contains(r'$16 ft$'));
  });

  test(
      'LatexSanitizer strips leaked OCR prompt prefix and normalizes PUA glyphs',
      () {
    const input =
        'Question Number: 01 Question Stem with LaTeX Math Expressions: \uF06C=0, \uF06C = 500 nm';
    final out = LatexSanitizer.normalizeGlyphs(input);
    expect(out, equals('l=0, λ = 500 nm'));
  });

  test(
      'LatexSanitizer does not borrow closing dollar from a later math expression',
      () {
    const input = r'It costs $5 then $x$ increases.';
    final out = LatexSanitizer.preprocessDocument(input);
    expect(out, contains(r'\$5'));
    expect(out, contains(r'$x$'));
  });

  test(
      'LatexSanitizer normalizes unsupported macros and double-braced subscripts',
      () {
    final tex = LatexSanitizer.sanitizeTexExpression(
      r'\\lim_{{x\to 0}} \ce{H2O} + 30\degree \implies y ^ { 2 }',
    );
    expect(tex, contains(r'\lim_{x\to 0}'));
    expect(tex, contains(r'\mathrm{H_{2}O}'));
    expect(tex, contains(r'30^{\circ}'));
    expect(tex, contains(r'\Rightarrow'));
    expect(tex, contains('y^{2}'));
  });

  testWidgets('QuestionText renders mixed Bangla + KaTeX without throwing',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: QuestionText(
            r'$y = \frac{1}{x}$ হলে, $y_{98} = কত?$',
            style: TextStyle(fontSize: 16),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  test('a price before a formula in brackets stays a price', () {
    expect(LatexSanitizer.preprocessDocument(r'Price is $2, or ($x$).'),
        r'Price is \$2, or ($x$).');
    expect(LatexSanitizer.preprocessDocument(r'Pick $2, 10$ now'),
        r'Pick $2, 10$ now');
  });

  String typeset(String s) => [
        for (final p in LatexSanitizer.plainPowers(s))
          p.isTex ? '\$${p.text}\$' : p.text
      ].join();

  test('powers typed as plain text are typeset, the rest stays', () {
    expect(typeset('x^7 + 1/5 x^2'), r'$x^{7}$ + 1/5 $x^{2}$');
    expect(typeset('3x^2y'), r'3$x^{2}$y');
    expect(typeset('(x^2)^3 y^4z^5'), r'($x^{2}$$)^{3}$ $y^{4}$$z^{5}$');
    expect(typeset('(a+b)^2'), r'(a+b$)^{2}$');
    expect(
        typeset('6.02 x 10^−23 cm^3'), r'6.02 x $10^{-23}$ $\mathrm{cm}^{3}$');
    expect(typeset('9.8 m/s^2'), r'9.8 m/$\mathrm{s}^{2}$');
    expect(typeset('e^x, 2^n, (1+x)^n; not a^b'),
        r'$e^{x}$, $2^{n}$, (1+x$)^{n}$; not a^b');
  });

  test('unclear powers, formulas and text without powers are left alone', () {
    for (final s in [
      'x^1/2',
      '2^3.5',
      '2^3^2',
      '2^123^2',
      'x^(2)^3',
      r'$x^2$ and y^2',
      'No power, just a caret ^ here',
      'It costs 5 taka',
    ]) {
      expect(typeset(s), s);
    }
  });

  testWidgets('a plain power is drawn without the caret', (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: QuestionText('Integrate x^7 dx',
                style: TextStyle(fontSize: 16)))));
    expect(find.textContaining('^'), findsNothing);
    expect(find.byType(Math), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a minus or a number at the start stays what it is',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: QuestionText('- x^2 + 2', style: TextStyle(fontSize: 16)))));
    expect(find.textContaining('- ', findRichText: true), findsOneWidget);
    expect(find.textContaining('•', findRichText: true), findsNothing);
    expect(find.bySemanticsLabel('- x^2 + 2'), findsOneWidget);
  });
}
