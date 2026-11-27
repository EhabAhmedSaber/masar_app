import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../di/injection_container.dart';
import '../widgets/main_shell.dart';

// Screens & Cubits
import '../../features/auth/presentation/pages/login_screen.dart';
import '../../features/auth/presentation/pages/onboarding_screen.dart';
import '../../features/auth/presentation/pages/register_screen.dart';
import '../../features/auth/presentation/pages/splash_screen.dart';

import '../../features/home/presentation/cubit/home_cubit.dart';
import '../../features/home/presentation/pages/home_screen.dart';
import '../../features/home/presentation/pages/categories_screen.dart';
import '../../features/home/domain/repositories/home_repository.dart';

import '../../features/courses/data/models/course_model.dart';
import '../../features/courses/presentation/cubit/courses_cubit.dart';
import '../../features/courses/presentation/pages/course_details_screen.dart';
import '../../features/courses/presentation/pages/courses_screen.dart';

import '../../features/my_courses/presentation/cubit/my_courses_cubit.dart';
import '../../features/my_courses/presentation/pages/my_courses_screen.dart';

import '../../features/lessons/presentation/cubit/lesson_cubit.dart';
import '../../features/lessons/presentation/pages/lesson_details_screen.dart';

import '../../features/quizzes/presentation/cubit/quiz_cubit.dart';
import '../../features/quizzes/presentation/pages/quiz_screen.dart';

import '../../features/exams/presentation/cubit/exams_cubit.dart';
import '../../features/exams/presentation/pages/exams_screen.dart';

import '../../features/wallet/presentation/cubit/wallet_cubit.dart';
import '../../features/wallet/presentation/pages/wallet_screen.dart';

import '../../features/grades/data/models/grades_model.dart';
import '../../features/grades/presentation/pages/grades_screen.dart';

import '../../features/notifications/data/models/notification_model.dart';
import '../../features/notifications/presentation/pages/notifications_screen.dart';

import '../../features/profile/presentation/cubit/profile_cubit.dart';
import '../../features/profile/presentation/pages/profile_screen.dart';

import '../../features/margin/presentation/cubit/margin_cubit.dart';
import '../../features/margin/presentation/pages/margin_screen.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'root');

class AppRouter {
  AppRouter._();

  static final GoRouter router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    routes: [
      // Splash
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),

      // Onboarding
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),

      // Login
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),

      // Register
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),

      // Categories
      GoRoute(
        path: '/categories',
        builder: (context, state) {
          final passedCategories = state.extra as List<CategoryModel>?;
          if (passedCategories != null && passedCategories.isNotEmpty) {
            return CategoriesScreen(categories: passedCategories);
          }
          return FutureBuilder<List<CategoryModel>>(
            future: sl<HomeRepository>().getCategories(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              final cats = snapshot.data ?? [];
              return CategoriesScreen(categories: cats);
            },
          );
        },
      ),

      // Courses Catalog
      GoRoute(
        path: '/courses',
        builder: (context, state) {
          final query = state.uri.queryParameters['q'];
          final categoryIdStr = state.uri.queryParameters['category_id'];
          final categoryId =
              categoryIdStr != null ? int.tryParse(categoryIdStr) : null;
          final isFree = state.uri.queryParameters['free'] == '1' ||
              state.uri.queryParameters['free'] == 'true';
          final gradeLevelIdStr = state.uri.queryParameters['grade_level_id'];
          final gradeLevelId =
              gradeLevelIdStr != null ? int.tryParse(gradeLevelIdStr) : null;

          return BlocProvider<CoursesCubit>(
            create: (_) => sl<CoursesCubit>(),
            child: CoursesScreen(
              initialQuery: query,
              initialCategoryId: categoryId,
              initialIsFreeOnly: isFree,
              initialGradeLevelId: gradeLevelId,
            ),
          );
        },
      ),

      // Course Details
      GoRoute(
        path: '/courses/:id',
        builder: (context, state) {
          final courseId = int.parse(state.pathParameters['id']!);
          return BlocProvider<CourseDetailsCubit>(
            create: (_) => sl<CourseDetailsCubit>(),
            child: CourseDetailsScreen(courseId: courseId),
          );
        },
      ),

      // Lesson Details
      GoRoute(
        path: '/lessons/:id',
        builder: (context, state) {
          final lessonId = int.parse(state.pathParameters['id']!);
          return BlocProvider<LessonCubit>(
            create: (_) => sl<LessonCubit>(),
            child: LessonDetailsScreen(lessonId: lessonId),
          );
        },
      ),

      // Quiz Session
      GoRoute(
        path: '/quiz/:lessonId',
        builder: (context, state) {
          final lessonId = int.parse(state.pathParameters['lessonId']!);
          final isExam = state.uri.queryParameters['is_exam'] == 'true' ||
              state.uri.queryParameters['type'] == 'exam' ||
              state.extra == 'exam';
          return BlocProvider<QuizCubit>(
            create: (_) => sl<QuizCubit>(),
            child: QuizScreen(lessonId: lessonId, isExam: isExam),
          );
        },
      ),

      // Grades
      GoRoute(
        path: '/grades',
        builder: (context, state) => BlocProvider<GradesCubit>(
          create: (_) => sl<GradesCubit>(),
          child: const GradesScreen(),
        ),
      ),

      // Notifications
      GoRoute(
        path: '/notifications',
        builder: (context, state) => BlocProvider<NotificationsCubit>(
          create: (_) => sl<NotificationsCubit>(),
          child: const NotificationsScreen(),
        ),
      ),

      // Margin (كراسة الغلطات)
      GoRoute(
        path: '/margin',
        builder: (context, state) => BlocProvider<MarginCubit>(
          create: (_) => sl<MarginCubit>(),
          child: const MarginScreen(),
        ),
      ),

      // Stateful Main Shell with 5 branches
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShell(navigationShell: navigationShell);
        },
        branches: [
          // Branch 0: Home
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => BlocProvider.value(
                  value: sl<HomeCubit>(),
                  child: const HomeScreen(),
                ),
              ),
            ],
          ),

          // Branch 1: My Courses
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/my-courses',
                builder: (context, state) => BlocProvider<MyCoursesCubit>(
                  create: (_) => sl<MyCoursesCubit>(),
                  child: const MyCoursesScreen(),
                ),
              ),
            ],
          ),

          // Branch 2: Exams
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/exams',
                builder: (context, state) => BlocProvider<ExamsCubit>(
                  create: (_) => sl<ExamsCubit>(),
                  child: const ExamsScreen(),
                ),
              ),
            ],
          ),

          // Branch 3: Wallet
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/wallet',
                builder: (context, state) => BlocProvider<WalletCubit>(
                  create: (_) => sl<WalletCubit>(),
                  child: const WalletScreen(),
                ),
              ),
            ],
          ),

          // Branch 4: Profile
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => BlocProvider<ProfileCubit>(
                  create: (_) => sl<ProfileCubit>(),
                  child: const ProfileScreen(),
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
