import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masar_app/features/courses/data/models/course_model.dart';
import 'package:masar_app/features/courses/domain/repositories/courses_repository.dart';
import 'package:masar_app/features/home/data/models/home_data_model.dart';
import 'package:masar_app/features/home/domain/repositories/home_repository.dart';
import 'package:masar_app/features/home/presentation/cubit/home_cubit.dart';
import 'package:masar_app/features/home/presentation/pages/home_screen.dart';
import 'package:masar_app/features/margin/data/models/margin_model.dart';
import 'package:masar_app/features/margin/domain/repositories/margin_repository.dart';

class FakeHomeRepository implements HomeRepository {
  HomeDataModel homeDataToReturn;

  FakeHomeRepository({required this.homeDataToReturn});

  @override
  Future<HomeDataModel> getHomeData() async => homeDataToReturn;

  @override
  Future<List<CategoryModel>> getCategories() async => [];

  @override
  Future<List<CourseModel>> getCourses({
    String? query,
    int? categoryId,
    int? gradeLevelId,
  }) async =>
      [];
}

class FakeCoursesRepository implements CoursesRepository {
  Map<String, dynamic> purchaseResponseToReturn = {'wallet_balance': 150.0};
  int? lastPurchasedCourseId;

  @override
  Future<Map<String, dynamic>> purchaseCourse(int courseId) async {
    lastPurchasedCourseId = courseId;
    return purchaseResponseToReturn;
  }

  @override
  Future<List<CourseModel>> getCourses({
    String? query,
    int? categoryId,
    int? gradeLevelId,
  }) async =>
      [];

  @override
  Future<CourseModel> getCourseDetails(int courseId) async =>
      throw UnimplementedError();

  @override
  Future<CourseCurriculumModel> getCourseCurriculum(int courseId) async =>
      throw UnimplementedError();
}

class FakeMarginRepository implements MarginRepository {
  MarginDataModel marginToReturn = const MarginDataModel(count: 0, items: []);

  @override
  Future<MarginDataModel> getMargin() async => marginToReturn;
}

void main() {
  group('Today Models JSON Parsing', () {
    test('TodayExamModel parses upcoming and available correctly', () {
      final jsonUpcoming = {
        'id': 101,
        'title': 'امتحان الفيزياء الشامل',
        'course': {'id': 5, 'title': 'فيزياء الثانوية'},
        'status': 'upcoming',
        'seconds_until_start': 120,
      };

      final examUpcoming = TodayExamModel.fromJson(jsonUpcoming);
      expect(examUpcoming.id, 101);
      expect(examUpcoming.title, 'امتحان الفيزياء الشامل');
      expect(examUpcoming.courseId, 5);
      expect(examUpcoming.courseTitle, 'فيزياء الثانوية');
      expect(examUpcoming.isUpcoming, isTrue);
      expect(examUpcoming.secondsUntilStart, 120);

      final jsonAvailable = {
        'id': 102,
        'title': 'امتحان الكيمياء',
        'status': 'available',
        'seconds_until_start': 0,
      };

      final examAvailable = TodayExamModel.fromJson(jsonAvailable);
      expect(examAvailable.isAvailable, isTrue);
    });

    test('MarginItemModel and MarginDataModel parse correctly', () {
      final jsonMargin = {
        'count': 1,
        'items': [
          {
            'id': 1,
            'question': '<p>ما هي وحدة قياس القوة؟</p>',
            'your_answer': 'جول',
            'correct_answer': 'نيوتن',
            'lesson_id': 20,
            'lesson_title': 'قوانين نيوتن',
          }
        ]
      };

      final marginData = MarginDataModel.fromJson(jsonMargin);
      expect(marginData.count, 1);
      expect(marginData.items.length, 1);
      expect(marginData.items.first.question, '<p>ما هي وحدة قياس القوة؟</p>');
      expect(marginData.items.first.yourAnswer, 'جول');
      expect(marginData.items.first.correctAnswer, 'نيوتن');
      expect(marginData.items.first.lessonId, 20);
      expect(marginData.items.first.lessonTitle, 'قوانين نيوتن');
    });

    test('TodayModel parses margin, exam, wallet_balance, and offer', () {
      final jsonToday = {
        'wallet_balance': 350.5,
        'exam': {
          'id': 7,
          'title': 'امتحان الرياضيات',
          'status': 'available',
        },
        'margin': {
          'count': 0,
          'items': [],
        },
        'offer': {
          'id': 12,
          'title': 'مراجعة التفاضل والتكامل',
          'price': 100.0,
        }
      };

      final today = TodayModel.fromJson(jsonToday);
      expect(today.walletBalance, 350.5);
      expect(today.exam?.id, 7);
      expect(today.margin?.count, 0);
      expect(today.offer?.id, 12);
      expect(today.offer?.price, 100.0);
    });

    test('HomeDataModel parses legacy fields and today key together', () {
      final jsonHome = {
        'continue': {
          'course_id': 1,
          'course_title': 'كورس الأحياء',
          'lesson_id': 10,
          'lesson_title': 'الخلية والوراثة',
          'progress_percent': 65,
        },
        'categories': [],
        'suggested': [],
        'today': {
          'wallet_balance': 200.0,
          'margin': {'count': 0, 'items': []},
        }
      };

      final homeData = HomeDataModel.fromJson(jsonHome);
      expect(homeData.continueLearning?.courseTitle, 'كورس الأحياء');
      expect(homeData.continueLearning?.lessonId, 10);
      expect(homeData.continueLearning?.progressPercent, 65.0);
      expect(homeData.today?.walletBalance, 200.0);
    });
  });

  group('HomeCubit Tests', () {
    test('loadHomeData emits HomeLoaded with today data', () async {
      final fakeHomeRepo = FakeHomeRepository(
        homeDataToReturn: const HomeDataModel(
          today: TodayModel(
            walletBalance: 250.0,
            margin: MarginDataModel(count: 0, items: []),
          ),
        ),
      );

      final cubit = HomeCubit(
        homeRepository: fakeHomeRepo,
        coursesRepository: FakeCoursesRepository(),
        marginRepository: FakeMarginRepository(),
      );

      await cubit.loadHomeData();

      expect(cubit.state, isA<HomeLoaded>());
      final loaded = cubit.state as HomeLoaded;
      expect(loaded.homeData.today?.walletBalance, 250.0);
    });

    test('updateTodayExamStatus updates exam status to available', () async {
      final fakeHomeRepo = FakeHomeRepository(
        homeDataToReturn: const HomeDataModel(
          today: TodayModel(
            exam: TodayExamModel(
              id: 99,
              title: 'امتحان تجريبي',
              status: 'upcoming',
              secondsUntilStart: 30,
            ),
          ),
        ),
      );

      final cubit = HomeCubit(
        homeRepository: fakeHomeRepo,
        coursesRepository: FakeCoursesRepository(),
        marginRepository: FakeMarginRepository(),
      );

      await cubit.loadHomeData();
      cubit.updateTodayExamStatus('available');

      final loaded = cubit.state as HomeLoaded;
      expect(loaded.homeData.today?.exam?.status, 'available');
      expect(loaded.homeData.today?.exam?.secondsUntilStart, 0);
    });

    test('purchaseOffer updates wallet balance and clears offer', () async {
      final fakeHomeRepo = FakeHomeRepository(
        homeDataToReturn: const HomeDataModel(
          today: TodayModel(
            walletBalance: 300.0,
            offer: CourseModel(
              id: 55,
              title: 'كورس العرض',
              price: 150.0,
            ),
          ),
        ),
      );
      final fakeCoursesRepo = FakeCoursesRepository();
      fakeCoursesRepo.purchaseResponseToReturn = {'wallet_balance': 150.0};

      final cubit = HomeCubit(
        homeRepository: fakeHomeRepo,
        coursesRepository: fakeCoursesRepo,
        marginRepository: FakeMarginRepository(),
      );

      await cubit.loadHomeData();
      final success = await cubit.purchaseOffer(55);

      expect(success, isTrue);
      expect(fakeCoursesRepo.lastPurchasedCourseId, 55);

      final loaded = cubit.state as HomeLoaded;
      expect(loaded.homeData.today?.offer, isNull);
      expect(loaded.homeData.today?.walletBalance, 150.0);
    });

    test('updateTodayMargin updates today.margin without reloading entire home', () async {
      final fakeHomeRepo = FakeHomeRepository(
        homeDataToReturn: const HomeDataModel(
          today: TodayModel(
            margin: MarginDataModel(count: 3, items: []),
          ),
        ),
      );

      final cubit = HomeCubit(
        homeRepository: fakeHomeRepo,
        coursesRepository: FakeCoursesRepository(),
        marginRepository: FakeMarginRepository(),
      );

      await cubit.loadHomeData();
      expect((cubit.state as HomeLoaded).homeData.today?.margin?.count, 3);

      cubit.updateTodayMargin(const MarginDataModel(count: 0, items: []));
      expect((cubit.state as HomeLoaded).homeData.today?.margin?.count, 0);
    });
  });

  group('TodayExamCard Widget Tests', () {
    testWidgets('renders available exam with start button', (tester) async {
      final exam = const TodayExamModel(
        id: 1,
        title: 'امتحان الأحياء النهائي',
        courseTitle: 'أحياء الصف الثالث الثانوي',
        status: 'available',
        secondsUntilStart: 0,
      );

      bool startClicked = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TodayExamCard(
              exam: exam,
              onExamStart: () {
                startClicked = true;
              },
            ),
          ),
        ),
      );

      expect(find.text('امتحان الأحياء النهائي'), findsOneWidget);
      expect(find.text('أحياء الصف الثالث الثانوي'), findsOneWidget);
      expect(find.text('متاح الآن'), findsOneWidget);
      expect(find.text('دخول الامتحان'), findsOneWidget);

      await tester.tap(find.text('دخول الامتحان'));
      expect(startClicked, isTrue);
    });

    testWidgets('renders upcoming countdown for upcoming exam', (tester) async {
      final exam = const TodayExamModel(
        id: 2,
        title: 'امتحان الكيمياء العضوية',
        courseTitle: 'كيمياء',
        status: 'upcoming',
        secondsUntilStart: 7200, // 2 hours
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TodayExamCard(exam: exam),
          ),
        ),
      );

      expect(find.text('امتحان الكيمياء العضوية'), findsOneWidget);
      expect(find.text('قادم قريباً'), findsOneWidget);
      expect(find.textContaining('يبدأ خلال: 02:00:00'), findsOneWidget);
    });
  });
}
