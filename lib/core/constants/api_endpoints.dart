class ApiEndpoints {
  ApiEndpoints._();

  /// Base URL
  static const String baseUrl = 'https://masar-academy.cybercodeeg.com/';
  static const String defaultBaseUrl = baseUrl;

  static const String apiV1 = '/api/v1';

  // Auth
  static const String register = '$apiV1/auth/register';
  static const String login = '$apiV1/auth/login';
  static const String logout = '$apiV1/auth/logout';

  // Profile
  static const String me = '$apiV1/me';
  static const String changePassword = '$apiV1/me/password';

  // Catalog
  static const String home = '$apiV1/home';
  static const String categories = '$apiV1/categories';
  static const String courses = '$apiV1/courses';
  static String courseDetails(int id) => '$courses/$id';
  static String courseCurriculum(int id) => '$courses/$id/curriculum';
  static String purchaseCourse(int id) => '$courses/$id/purchase';

  // My Courses
  static const String myCourses = '$apiV1/my-courses';

  // Lessons
  static const String lessons = '$apiV1/lessons';
  static String lessonDetails(int id) => '$lessons/$id';
  static String openLesson(int id) => '$lessons/$id/open';
  static String lessonProgress(int id) => '$lessons/$id/progress';
  static String lessonNote(int id) => '$lessons/$id/note';
  static String lessonQuiz(int id) => '$lessons/$id/quiz';
  static String startLessonQuiz(int id) => '$lessons/$id/quiz/start';

  // Quiz Attempts
  static const String quizAttempts = '$apiV1/quiz-attempts';
  static String submitAttempt(int id) => '$quizAttempts/$id/submit';
  static String getAttemptResult(int id) => '$quizAttempts/$id';

  // Exams
  static const String exams = '$apiV1/exams';
  static String startExam(int id) => '$exams/$id/start';

  // Margin (كراسة الغلطات)
  static const String margin = '$apiV1/margin';

  // Grades
  static const String grades = '$apiV1/grades';

  // Wallet
  static const String wallet = '$apiV1/wallet';
  static const String validateCard = '$apiV1/wallet/validate-card';
  static const String recharge = '$apiV1/wallet/recharge';

  // Notifications
  static const String notifications = '$apiV1/notifications';
  static String markNotificationRead(int id) => '$notifications/$id/read';
}
