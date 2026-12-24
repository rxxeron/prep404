import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/models/question.dart';
import 'package:prep404/core/utils/question_clean.dart';

/// The texts are real ones from the question bank.
void main() {
  test('the answer is taken out of a question', () {
    for (final (text, clean) in [
      (
        "দ্রবণের pH এর মান কত? [JB'17] [Ans: d]",
        "দ্রবণের pH এর মান কত? [JB'17]"
      ),
      (
        "কোনটি পাওয়া যায়? [JU'22-23 | Ans: b]",
        "কোনটি পাওয়া যায়? [JU'22-23]"
      ),
      (
        "মূলদ্বয় বাস্তব হলে - [Ctg.B, MB'22] | Ans: b]",
        "মূলদ্বয় বাস্তব হলে - [Ctg.B, MB'22]"
      ),
      (
        'What is the antonym of "sluggish"? (Ans: c)',
        'What is the antonym of "sluggish"?'
      ),
      ('বলের মান কত হবে? Ans: D', 'বলের মান কত হবে?'),
      (
        'Antonym of "sluggish" is- Ans c][11-12]',
        'Antonym of "sluggish" is-[11-12]'
      ),
      ('ক) Aberration খ) Deviation উত্তর: ঘ', 'ক) Aberration খ) Deviation'),
      ('কোনটি কাজ? | উত্তরঃ (d) গোলাকার।', 'কোনটি কাজ?'),
      (
        'সমীকরণের- [Ans: b] (i) যোগফল (ii) গুণফল',
        'সমীকরণের-  (i) যোগফল (ii) গুণফল'
      ),
      (
        'Block Head means-\n\n## Solve\nসঠিক উত্তর হচ্ছে A',
        'Block Head means-'
      ),
    ]) {
      expect(QuestionClean.stem(text), clean);
    }
  });

  test('and out of an option, with the explanation behind it', () {
    for (final (text, clean) in [
      ('7 [Ans: b]', '7'),
      ('Never Ans: b', 'Never'),
      ('Transitive Ans.d', 'Transitive'),
      ('-6 **Answer:** a **Solution:** x', '-6'),
      ('স্ত্রীর ব্যাখ্যা: বর্তমান পাঠ্যক্রমভুক্ত নয়। Ans: B.', 'স্ত্রীর'),
      ('young Explanation: C এখানে under age', 'young'),
      ('a ninety-day #### Correct Answer: D - "a ninety-day"', 'a ninety-day'),
      ('8টি উত্তর: গ মানবদেহে প্রতি পায়ে', '8টি'),
      ('ভর সংখ্যা ভিন্ন সঠিক উত্তর : ক.', 'ভর সংখ্যা ভিন্ন'),
      ('[accepted] #### Explanation: it is', '[accepted]'),
      ('whose --- ### Grammar Review', 'whose'),
    ]) {
      expect(QuestionClean.option(text), clean);
    }
  });

  test('words that only look like it stay', () {
    for (final s in [
      'Choose the correct answer.',
      'Find the correct answer. What would have happened?',
      'একটি নৌকা উত্তর দিকে যাচ্ছে। বেগ কত?',
      'সঠিক উত্তরের জন্য ১ নম্বর যোগ হবে',
      'কোনটি দ্বারা ব্যাখ্যা করা যায় না?',
      'What is the molarity of the solution?',
      'The answer is blowing in the wind.',
      'Calculate the speed. [Answer in SI units]',
      'কম্পাসের কাঁটা কোন দিকে থাকে? [উত্তর মেরু]',
    ]) {
      expect(QuestionClean.stem(s), s);
    }
    for (final s in [
      'উত্তর কোরিয়া',
      'সমাধান প্রক্রিয়া',
      'solve',
      'I didn’t know the answer',
      'x = 1\n### increment\nx += 1\nprint(x)',
      // The whole option: then there is nothing better to show.
      'Ans: D',
    ]) {
      expect(QuestionClean.option(s), s);
    }
  });

  test('an exam question comes in clean, its explanation stays whole', () {
    final q = Question.fromJson({
      'id': 'q1',
      'stem': 'বলের একক কী? [Ans: a]',
      'options': [
        {'pos': 1, 'body': 'নিউটন'},
        {'pos': 2, 'body': 'জুল ব্যাখ্যা: বল = ভর × ত্বরণ'},
      ],
      'explanation': 'বল = ভর × ত্বরণ। Ans: a',
    });
    expect(q.text, 'বলের একক কী?');
    expect(q.options.map((o) => o.text), ['নিউটন', 'জুল']);
    expect(q.explanation, 'বল = ভর × ত্বরণ। Ans: a');
  });
}
