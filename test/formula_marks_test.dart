import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/utils/formula_marks.dart';
import 'package:prep404/core/utils/latex_sanitizer.dart';
import 'package:prep404/features/exam/presentation/widgets/katex_question_view.dart';

/// The texts are real ones from the question bank.
void main() {
  String read(String s) => LatexSanitizer.preprocessDocument(s);

  test('a formula without marks gets them, the words around it do not', () {
    expect(read(r'\int \frac{dx}{\sqrt{x}} = ?'),
        r'$\int \frac{dx}{\sqrt{x}}$ = ?');
    expect(read(r'What is the value of \frac{1}{2} + \frac{1}{3}?'),
        r'What is the value of $\frac{1}{2} + \frac{1}{3}$?');
    expect(read(r'\sin^{2}\theta এর পর্যায় কত?'),
        r'$\sin^{2}\theta$ এর পর্যায় কত?');
    expect(read(r'x = \frac{1}{2} হলে y = \sqrt{3} হবে'),
        r'$x = \frac{1}{2}$ হলে $y = \sqrt{3}$ হবে');
  });

  test('two letters are a product when a formula runs into them', () {
    expect(read(r's = \frac{1}{2}at^{2} হলে'), r'$s = \frac{1}{2}at^{2}$ হলে');
    expect(read(r'v = \sqrt{2}as'), r'$v = \sqrt{2}as$');
    expect(read(r'Look at \frac{1}{2} of it'), r'Look at $\frac{1}{2}$ of it');
  });

  test('what has its marks stays as it is', () {
    for (final s in [
      r'If $x = \frac{1}{2}$ then $y$ is',
      r'\(\frac{1}{2}\) এর মান',
      r'$$\int_0^1 x\,dx$$',
      'কোনটি সঠিক?',
      'It costs 5 taka.',
    ]) {
      expect(read(s), s);
    }
  });

  test('chemistry and indices typed without marks are typeset', () {
    expect(read('H_2SO_4'), r'$\mathrm{H_{2}SO_{4}}$');
    expect(read('CH_{3}OH এর নাম কী?'), r'$\mathrm{CH_{3}OH}$ এর নাম কী?');
    expect(read('Ca^{2+}'), r'$Ca^{2+}$');
    expect(
        read('9.5 g FeSO_4 কে'), r'$9.5 \,\mathrm{g} \ \mathrm{FeSO_{4}}$ কে');
    expect(read('IP < K_sp'), r'$IP < K_{\text{sp}}$');
    expect(read('10.26 kJ mol^{-1}'),
        r'$10.26 \,\mathrm{kJ} \,\mathrm{mol}^{-1}$');
  });

  test('units and powers of ten stand in one formula', () {
    expect(read('বেগ কত ms^{-1}?'), r'বেগ কত $\mathrm{ms}^{-1}$?');
    expect(read('11.2 × 10^3'), r'$11.2 \times  10^{3}$');
    expect(read('6.02 x 10^23 টি'), r'$6.02 \times  10^{23}$ টি');
    // Not a power of ten: x stays a letter.
    expect(read('2x^{2} = 8'), r'$2x^{2} = 8$');
  });

  test('powers in round brackets and integrals with limits', () {
    expect(read('y = e^(-2t)'), r'$y = e^{-2t}$');
    expect(read('25^(-1/2) = ?'), r'$25^{-1/2}$ = ?');
    expect(read('e^(tanx) + c'), r'$e^{\tan x} + c$');
    expect(read('∫_0^4 √x dx = ?'), r'$\int _{0}^{4} \surd x dx$ = ?');
  });

  test('a power beside a formula that has its marks is typeset too', () {
    expect(read(r'চাপ $P$ হলে 10^5 Pa'), r'চাপ $P$ হলে $10^{5}$ Pa');
  });

  test('code that the question is about is left alone', () {
    for (final s in [
      r'printf("%d\n", a_1);',
      r'\n',
      'int a_1 = 5;',
      'a_1',
      'roll_no',
      '<br>',
      'HTML এ <b> ট্যাগের কাজ কী?',
      'Use `a_1` as a name.',
      'Run this:\n```\nx_1 = 2^3\n```\nWhat does it print?',
    ]) {
      expect(read(s), s);
    }
  });

  test('a matrix that lost its rows and columns gets them back', () {
    expect(read('\\begin{bmatrix} 1 -2 \n 3 4 \\end{bmatrix}'),
        r'$\begin{bmatrix}1 & -2 \\ 3 & 4\end{bmatrix}$');
    expect(read(r'$\begin{vmatrix} 1 2 3 4 \end{vmatrix}$'),
        r'$\begin{vmatrix}1 & 2 \\ 3 & 4\end{vmatrix}$');
    // Where the columns are unknown the numbers still stand apart.
    expect(read('\$\\begin{bmatrix} 1 2 3 \n 4 5 \\end{bmatrix}\$'),
        r'$\begin{bmatrix}1 \quad 2 \quad 3 \\ 4 \quad 5\end{bmatrix}$');
  });

  test('Bangla in a formula becomes words that can be read', () {
    expect(read(r'$\frac{\text{দূরত্ব}}{\text{সময়}}$'),
        contains('দূরত্ব / সময়'));
    expect(
        read(r'A \(\xrightarrow{শুষ্ক ইথার}\) B'), contains('—(শুষ্ক ইথার)→'));
    expect(read(r'\(\underline{বাংলা}\) শব্দটি'), '**বাংলা** শব্দটি');
    expect(read(r'$(১১১১০)_২$'), r'$(11110)_2$');
    expect(read(r'$\frac{\text{দূরত্ব}}{a/b}$'), contains('/ (a/b)'));
    expect(read(r'$A \xleftrightarrow{\text{তাপ}} B$'), contains('←(তাপ)→'));
  });

  test('a printed table keeps its cells', () {
    expect(read(r'$\begin{tabular}{cc}1 & 2 \\ 3 & 4\end{tabular}$').trim(),
        '1  |  2\n3  |  4');
    expect(
        read(r'\begin{table}[h] \begin{tabular}{|c|c|} \hline x & \frac{1}{2} \\ \hline \end{tabular} \end{table}')
            .trim(),
        r'x  |  $\frac{1}{2}$');
  });

  test('page markup', () {
    expect(read('10<sup>-4</sup> m'), '10⁻⁴ m');
    expect(read('H<sub>2</sub>O'), 'H₂O');
    expect(read('It gave me <u>trouble</u>.'),
        r'It gave me $\underline{\text{trouble}}$.');
    expect(
        read('প্রথম লাইন<br>দ্বিতীয় লাইন<br>'), 'প্রথম লাইন\nদ্বিতীয় লাইন');
  });

  test('half a pair of marks or braces does not show', () {
    expect(read(r'= 2$'), '= 2');
    expect(read(r'$x + 2y = 10'), 'x + 2y = 10');
    expect(read(r'$A^2} - 5I$'), r'$A^2 - 5I$');
    expect(read(r'\begin{array}{ll} x = 1'), 'x = 1');
    // Amounts of money stay amounts of money.
    expect(read(r'$5.00'), r'\$5.00');
    expect(read(r'US$ 1 = Tk. 36'), r'US$ 1 = Tk. 36');
    // And a number between marks is no amount.
    expect(read(r'$1,00,000$ বিট'), r'$1,00,000$ বিট');
    expect(read(r'$5!$'), r'$5!$');
  });

  test('a command that ran into the next letter is cut there', () {
    String tex(String s) => LatexSanitizer.sanitizeTexExpression(s);
    expect(tex(r'0.5\mum'), r'0.5\mu m');
    expect(tex(r'\triangleABC'), r'\triangle ABC');
    expect(tex(r'10^{-6}\Omegam'), r'10^{-6}\Omega m');
    for (final name in [
      r'\cdots',
      r'\triangleq',
      r'\circledast',
      r'\pitchfork',
      r'\multimap',
      r'\rightarrowtail'
    ]) {
      expect(tex(name), name);
    }
    // The space after a backslash is not the space before a power.
    expect(tex(r'\to\ ^{4}_{2}\text{He}'), r'\to\ ^{4}_{2}\text{He}');
    expect(tex(r'10^2 °C'), r'10^2{}^{\circ}C');
    expect(tex(r'10\AA'), r'10\text{Å}');
    expect(
        tex(r'\ce{2H2 + O2 ->[heat] 2H2O}'), contains(r'\xrightarrow{heat}'));
  });

  test('the readable fallback knows whole names', () {
    expect(LatexSanitizer.readableMathFallback(r'\int x \in A'), '∫ x ∈ A');
    expect(LatexSanitizer.readableMathFallback(r'\left(\frac{a}{b}\right'),
        '((a)/(b)');
  });

  test('reading a text twice changes nothing more', () {
    for (final s in [
      r'\int \frac{dx}{x} = ?',
      'H_2SO_4 ও 10^5 Pa',
      '\\begin{bmatrix} 1 -2 \n 3 4 \\end{bmatrix}',
    ]) {
      expect(read(read(s)), read(s));
    }
    expect(FormulaMarks.isNeeded('কোনটি সঠিক?'), isFalse);
  });

  testWidgets('no code is left on the screen', (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: MathTextSpan(
                text: r'\int \frac{dx}{x^{2}} এর মান H_2O এবং 10^5 Pa'))));
    expect(find.byType(Math), findsNWidgets(3));
    for (final code in [r'\', '_', '^', r'$']) {
      expect(find.textContaining(code), findsNothing, reason: code);
    }
    expect(tester.takeException(), isNull);
  });
}
