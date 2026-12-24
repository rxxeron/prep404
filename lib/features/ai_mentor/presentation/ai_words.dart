import 'package:flutter/widgets.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/repositories/ai_mentor_repository.dart';

/// What the learner reads while Bhaiya has not answered yet.
extension AiProgressWords on AiProgress {
  String words(BuildContext context) => switch (state) {
        'waiting' => context.tr(
            ahead == 1
                ? '1 question is ahead of yours'
                : '$ahead questions are ahead of yours',
            'তোমার আগে $ahead টি প্রশ্ন আছে'),
        'waking' => context.tr(
            'Bhaiya is waking up. The first answer can take about a minute',
            'ভাইয়া জেগে উঠছে। প্রথম উত্তরে মিনিটখানেক লাগতে পারে'),
        'reconnecting' =>
          context.tr('Connecting again', 'আবার সংযোগ করা হচ্ছে'),
        _ => context.tr('Bhaiya is thinking', 'ভাইয়া ভাবছে'),
      };
}

/// What the learner reads when there is no answer.
extension AiNoReplyWords on AiNoReply {
  String words(BuildContext context) => switch (code) {
        'quota_exceeded' => context.tr(
            'That was your last question for today. You can ask again after midnight.',
            'আজকের সব প্রশ্ন শেষ। রাত ১২টার পর আবার জিজ্ঞেস করতে পারবে।'),
        'exam_running' => context.tr(
            'Bhaiya rests while your ranked exam is running. Hand it in first.',
            'তোমার র‍্যাঙ্কড পরীক্ষা চলছে, তাই ভাইয়া এখন উত্তর দেবে না। আগে পরীক্ষাটা জমা দাও।'),
        'offline' => context.tr(
            'The connection dropped. Check your internet and try again.',
            'সংযোগ কেটে গেছে। ইন্টারনেট দেখে আবার চেষ্টা করো।'),
        _ => context.tr(
            'Bhaiya couldn’t answer this time. Your question is saved and doesn’t count towards today’s limit.',
            'ভাইয়া এবার উত্তর দিতে পারেনি। প্রশ্নটা জমা আছে, আজকের হিসাবেও ধরা হয়নি।'),
      };
}
