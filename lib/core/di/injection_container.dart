import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../network/api_client.dart';
import '../network/auth_interceptor.dart';
import '../storage/token_storage.dart';

// Auth
import '../../features/auth/data/datasources/auth_remote_data_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/presentation/cubit/auth_cubit.dart';

// Home
import '../../features/home/data/datasources/home_remote_data_source.dart';
import '../../features/home/data/repositories/home_repository_impl.dart';
import '../../features/home/domain/repositories/home_repository.dart';
import '../../features/home/presentation/cubit/home_cubit.dart';

// Courses
import '../../features/courses/data/datasources/courses_remote_data_source.dart';
import '../../features/courses/data/repositories/courses_repository_impl.dart';
import '../../features/courses/domain/repositories/courses_repository.dart';
import '../../features/courses/presentation/cubit/courses_cubit.dart';

// My Courses
import '../../features/my_courses/data/datasources/my_courses_remote_data_source.dart';
import '../../features/my_courses/data/repositories/my_courses_repository_impl.dart';
import '../../features/my_courses/domain/repositories/my_courses_repository.dart';
import '../../features/my_courses/presentation/cubit/my_courses_cubit.dart';

// Lessons
import '../../features/lessons/data/datasources/lessons_remote_data_source.dart';
import '../../features/lessons/data/repositories/lessons_repository_impl.dart';
import '../../features/lessons/domain/repositories/lessons_repository.dart';
import '../../features/lessons/presentation/cubit/lesson_cubit.dart';

// Quizzes
import '../../features/quizzes/data/datasources/quizzes_remote_data_source.dart';
import '../../features/quizzes/data/repositories/quizzes_repository_impl.dart';
import '../../features/quizzes/domain/repositories/quizzes_repository.dart';
import '../../features/quizzes/presentation/cubit/quiz_cubit.dart';

// Exams
import '../../features/exams/data/datasources/exams_remote_data_source.dart';
import '../../features/exams/data/repositories/exams_repository_impl.dart';
import '../../features/exams/domain/repositories/exams_repository.dart';
import '../../features/exams/presentation/cubit/exams_cubit.dart';

// Wallet
import '../../features/wallet/data/datasources/wallet_remote_data_source.dart';
import '../../features/wallet/data/repositories/wallet_repository_impl.dart';
import '../../features/wallet/domain/repositories/wallet_repository.dart';
import '../../features/wallet/presentation/cubit/wallet_cubit.dart';

// Margin (كراسة الغلطات)
import '../../features/margin/data/datasources/margin_remote_data_source.dart';
import '../../features/margin/data/repositories/margin_repository_impl.dart';
import '../../features/margin/domain/repositories/margin_repository.dart';
import '../../features/margin/presentation/cubit/margin_cubit.dart';

// Grades
import '../../features/grades/data/models/grades_model.dart';

// Notifications
import '../../features/notifications/data/models/notification_model.dart';

// Profile
import '../../features/profile/presentation/cubit/profile_cubit.dart';

final sl = GetIt.instance;

Future<void> initDependencies() async {
  // External
  final sharedPreferences = await SharedPreferences.getInstance();
  sl.registerLazySingleton<SharedPreferences>(() => sharedPreferences);
  sl.registerLazySingleton<FlutterSecureStorage>(
      () => const FlutterSecureStorage());

  // Core Storage
  sl.registerLazySingleton<TokenStorage>(() => TokenStorageImpl(
        prefs: sl(),
        secureStorage: sl(),
      ));

  // Core Network
  sl.registerLazySingleton<AuthInterceptor>(
      () => AuthInterceptor(tokenStorage: sl()));
  sl.registerLazySingleton<ApiClient>(
      () => ApiClient(authInterceptor: sl()));

  // 1. Auth Feature
  sl.registerLazySingleton<AuthRemoteDataSource>(
      () => AuthRemoteDataSourceImpl(apiClient: sl()));
  sl.registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(
        remoteDataSource: sl(),
        tokenStorage: sl(),
      ));
  sl.registerFactory<AuthCubit>(() => AuthCubit(authRepository: sl()));

  // 2. Home Feature
  sl.registerLazySingleton<HomeRemoteDataSource>(
      () => HomeRemoteDataSourceImpl(apiClient: sl()));
  sl.registerLazySingleton<HomeRepository>(
      () => HomeRepositoryImpl(remoteDataSource: sl()));
  sl.registerLazySingleton<HomeCubit>(() => HomeCubit(
        homeRepository: sl(),
        coursesRepository: sl(),
        marginRepository: sl(),
      ));

  // 3. Courses Feature
  sl.registerLazySingleton<CoursesRemoteDataSource>(
      () => CoursesRemoteDataSourceImpl(apiClient: sl()));
  sl.registerLazySingleton<CoursesRepository>(
      () => CoursesRepositoryImpl(remoteDataSource: sl()));
  sl.registerFactory<CoursesCubit>(() => CoursesCubit(repository: sl()));
  sl.registerFactory<CourseDetailsCubit>(
      () => CourseDetailsCubit(repository: sl()));

  // 4. My Courses Feature
  sl.registerLazySingleton<MyCoursesRemoteDataSource>(
      () => MyCoursesRemoteDataSourceImpl(apiClient: sl()));
  sl.registerLazySingleton<MyCoursesRepository>(
      () => MyCoursesRepositoryImpl(remoteDataSource: sl()));
  sl.registerFactory<MyCoursesCubit>(
      () => MyCoursesCubit(repository: sl()));

  // 5. Lessons Feature
  sl.registerLazySingleton<LessonsRemoteDataSource>(
      () => LessonsRemoteDataSourceImpl(apiClient: sl()));
  sl.registerLazySingleton<LessonsRepository>(
      () => LessonsRepositoryImpl(remoteDataSource: sl()));
  sl.registerFactory<LessonCubit>(() => LessonCubit(repository: sl()));

  // 6. Quizzes Feature
  sl.registerLazySingleton<QuizzesRemoteDataSource>(
      () => QuizzesRemoteDataSourceImpl(apiClient: sl()));
  sl.registerLazySingleton<QuizzesRepository>(
      () => QuizzesRepositoryImpl(remoteDataSource: sl()));
  sl.registerFactory<QuizCubit>(() => QuizCubit(
        repository: sl(),
        marginRepository: sl(),
      ));

  // 7. Exams Feature
  sl.registerLazySingleton<ExamsRemoteDataSource>(
      () => ExamsRemoteDataSourceImpl(apiClient: sl()));
  sl.registerLazySingleton<ExamsRepository>(
      () => ExamsRepositoryImpl(remoteDataSource: sl()));
  sl.registerFactory<ExamsCubit>(() => ExamsCubit(repository: sl()));

  // 8. Wallet Feature
  sl.registerLazySingleton<WalletRemoteDataSource>(
      () => WalletRemoteDataSourceImpl(apiClient: sl()));
  sl.registerLazySingleton<WalletRepository>(
      () => WalletRepositoryImpl(remoteDataSource: sl()));
  sl.registerFactory<WalletCubit>(() => WalletCubit(repository: sl()));

  // 8b. Margin Feature (كراسة الغلطات)
  sl.registerLazySingleton<MarginRemoteDataSource>(
      () => MarginRemoteDataSourceImpl(apiClient: sl()));
  sl.registerLazySingleton<MarginRepository>(
      () => MarginRepositoryImpl(remoteDataSource: sl()));
  sl.registerFactory<MarginCubit>(() => MarginCubit(repository: sl()));

  // 9. Grades Feature
  sl.registerFactory<GradesCubit>(() => GradesCubit(apiClient: sl()));

  // 10. Notifications Feature
  sl.registerFactory<NotificationsCubit>(
      () => NotificationsCubit(apiClient: sl()));

  // 11. Profile Feature
  sl.registerFactory<ProfileCubit>(
      () => ProfileCubit(apiClient: sl(), tokenStorage: sl()));
}
