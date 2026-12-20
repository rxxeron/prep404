import '../widgets/university_logo.dart' show UniversityLogo;

/// Bangla names for what the server only names in English.
const _universities = {
  'brac': 'ব্র্যাক বিশ্ববিদ্যালয় ব্রাক',
  'nsu': 'নর্থ সাউথ বিশ্ববিদ্যালয় এনএসইউ',
  'aiub': 'আমেরিকান ইন্টারন্যাশনাল ইউনিভার্সিটি এআইইউবি',
  'aust': 'আহছানউল্লা বিজ্ঞান ও প্রযুক্তি বিশ্ববিদ্যালয় আহসানউল্লাহ',
  'ewu': 'ইস্ট ওয়েস্ট বিশ্ববিদ্যালয়',
  'uiu': 'ইউনাইটেড ইন্টারন্যাশনাল ইউনিভার্সিটি ইউআইইউ',
  'uap': 'ইউনিভার্সিটি অব এশিয়া প্যাসিফিক এশিয়া প্যাসিফিক বিশ্ববিদ্যালয়',
  'iub': 'ইন্ডিপেন্ডেন্ট বিশ্ববিদ্যালয় আইইউবি',
  'buet': 'বাংলাদেশ প্রকৌশল বিশ্ববিদ্যালয় বুয়েট',
  'du': 'ঢাকা বিশ্ববিদ্যালয় ঢাবি',
};

const _subjects = {
  'english': 'ইংরেজি ইংলিশ',
  'general_mathematics': 'সাধারণ গণিত ম্যাথ',
  'higher_mathematics': 'উচ্চতর গণিত ম্যাথ',
  'physics': 'পদার্থবিজ্ঞান ফিজিক্স',
  'chemistry': 'রসায়ন কেমিস্ট্রি',
  'biology': 'জীববিজ্ঞান বায়োলজি',
  'drawing': 'অঙ্কন ড্রয়িং',
};

/// Bangla search words for a university code or subject slug, or ''.
String banglaNames(String key) =>
    _subjects[key.toLowerCase()] ??
    _universities[UniversityLogo.normalizeKey(key)] ??
    '';

/// Lower-cases and gives য়, ড় and ঢ় one spelling, since keyboards differ.
String _fold(String text) => text
    .toLowerCase()
    .replaceAll('\u09DF', '\u09AF\u09BC')
    .replaceAll('\u09DC', '\u09A1\u09BC')
    .replaceAll('\u09DD', '\u09A2\u09BC');

/// Whether every word of [query] appears in one of [fields].
bool matchesSearch(String query, Iterable<String> fields) {
  final haystack = _fold(fields.join(' '));
  return _fold(query)
      .split(RegExp(r'\s+'))
      .every((word) => haystack.contains(word));
}
