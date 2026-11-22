import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Per-attempt answer state used by OMR rows to rebuild only the changed item.
final examAnswersProvider =
    StateProvider.family<Map<String, String>, String>((ref, attemptKey) => {});
