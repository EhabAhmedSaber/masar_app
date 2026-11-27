class LockReasonHelper {
  LockReasonHelper._();

  static const String notStarted = 'not_started';
  static const String ended = 'ended';
  static const String quizItem = 'quiz_item';
  static const String noQuiz = 'no_quiz';
  static const String notEnrolled = 'not_enrolled';
  static const String previousQuizRequired = 'previous_quiz_required';
  static const String previousQuizNotPassed = 'previous_quiz_not_passed';
  static const String previousVideoRequired = 'previous_video_required';
  static const String videoNotOpened = 'video_not_opened';

  static String getReasonArabicMessage(String? reason, {String? defaultMessage}) {
    if (reason == null || reason.isEmpty) {
      return defaultMessage ?? 'هذا المحتوى مقفل حالياً';
    }

    switch (reason.trim().toLowerCase()) {
      case notStarted:
        return 'المحتوى لسه ما بدأش';
      case ended:
        return 'وقت المحتوى خلّص';
      case quizItem:
        return 'ده امتحان، ما يتفتحش كفيديو';
      case noQuiz:
        return 'الامتحان لسه مش متجهز';
      case notEnrolled:
        return 'يجب الاشتراك في الكورس أولاً';
      case previousVideoRequired:
        return 'يجب مشاهدة الفيديو السابق أولاً';
      case previousQuizRequired:
        return 'يجب حل الاختبار السابق أولاً';
      case previousQuizNotPassed:
        return 'يجب اجتياز الاختبار السابق أولاً';
      case videoNotOpened:
        return 'يجب فتح ومشاهدة الفيديو أولاً لتمكين الاختبار';
      default:
        return defaultMessage ?? 'هذا المحتوى مقفل حالياً';
    }
  }
}
