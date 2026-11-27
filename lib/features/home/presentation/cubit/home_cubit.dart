import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masar_app/core/di/injection_container.dart';
import 'package:masar_app/features/courses/data/models/course_model.dart';
import 'package:masar_app/features/courses/domain/repositories/courses_repository.dart';
import 'package:masar_app/features/home/data/models/home_data_model.dart';
import 'package:masar_app/features/home/domain/repositories/home_repository.dart';
import 'package:masar_app/features/margin/data/models/margin_model.dart';
import 'package:masar_app/features/margin/domain/repositories/margin_repository.dart';

abstract class HomeState {
  const HomeState();
}

class HomeInitial extends HomeState {
  const HomeInitial();
}

class HomeLoading extends HomeState {
  const HomeLoading();
}

class HomeLoaded extends HomeState {
  final HomeDataModel homeData;
  final List<CategoryModel> categories;
  final List<CourseModel> courses;
  final bool isPurchasingOffer;

  const HomeLoaded({
    required this.homeData,
    required this.categories,
    required this.courses,
    this.isPurchasingOffer = false,
  });

  HomeLoaded copyWith({
    HomeDataModel? homeData,
    List<CategoryModel>? categories,
    List<CourseModel>? courses,
    bool? isPurchasingOffer,
  }) {
    return HomeLoaded(
      homeData: homeData ?? this.homeData,
      categories: categories ?? this.categories,
      courses: courses ?? this.courses,
      isPurchasingOffer: isPurchasingOffer ?? this.isPurchasingOffer,
    );
  }
}

class HomeError extends HomeState {
  final String message;
  const HomeError(this.message);
}

class HomeCubit extends Cubit<HomeState> {
  final HomeRepository homeRepository;
  final CoursesRepository? coursesRepository;
  final MarginRepository? marginRepository;

  HomeCubit({
    required this.homeRepository,
    this.coursesRepository,
    this.marginRepository,
  }) : super(const HomeInitial());

  CoursesRepository get _coursesRepo =>
      coursesRepository ?? sl<CoursesRepository>();

  MarginRepository get _marginRepo =>
      marginRepository ?? sl<MarginRepository>();

  Future<void> loadHomeData() async {
    emit(const HomeLoading());
    try {
      final homeData = await homeRepository.getHomeData();
      var categories = homeData.categories;
      if (categories.isEmpty) {
        try {
          categories = await homeRepository.getCategories();
        } catch (_) {}
      }

      var courses = homeData.recommendedCourses;
      if (courses.isEmpty) {
        try {
          courses = await homeRepository.getCourses();
        } catch (_) {}
      }

      emit(HomeLoaded(
        homeData: homeData,
        categories: categories,
        courses: courses,
      ));
    } catch (e) {
      emit(HomeError(e.toString()));
    }
  }

  /// Updates the local exam status (e.g. from upcoming to available when countdown ends)
  void updateTodayExamStatus(String status) {
    if (state is HomeLoaded) {
      final current = state as HomeLoaded;
      final currentToday = current.homeData.today;
      if (currentToday != null && currentToday.exam != null) {
        final updatedExam = currentToday.exam!.copyWith(
          status: status,
          secondsUntilStart: 0,
        );
        final updatedToday = currentToday.copyWith(exam: updatedExam);
        emit(current.copyWith(
          homeData: current.homeData.copyWith(today: updatedToday),
        ));
      }
    }
  }

  /// Purchases the course offer with wallet balance: POST /api/v1/courses/{offer.id}/purchase
  Future<bool> purchaseOffer(int courseId) async {
    if (state is HomeLoaded) {
      final current = state as HomeLoaded;
      emit(current.copyWith(isPurchasingOffer: true));
      try {
        final res = await _coursesRepo.purchaseCourse(courseId);
        final dynamic rawBalance = res['wallet_balance'] ??
            res['balance'] ??
            (res['data'] is Map ? (res['data']['wallet_balance'] ?? res['data']['balance']) : null);

        final double? updatedBalance = (rawBalance as num?)?.toDouble();

        final currentToday = current.homeData.today;
        if (currentToday != null) {
          final newBalance = updatedBalance ??
              ((currentToday.walletBalance - (currentToday.offer?.price ?? 0)).clamp(0.0, double.infinity));

          final updatedToday = currentToday.copyWith(
            clearOffer: true,
            walletBalance: newBalance,
          );

          emit(current.copyWith(
            isPurchasingOffer: false,
            homeData: current.homeData.copyWith(today: updatedToday),
          ));
          return true;
        }
        emit(current.copyWith(isPurchasingOffer: false));
        return true;
      } catch (e) {
        emit(current.copyWith(isPurchasingOffer: false));
        return false;
      }
    }
    return false;
  }

  /// Re-fetches margin fresh from GET /api/v1/margin and updates today.margin without reload
  Future<void> refreshMargin() async {
    if (state is HomeLoaded) {
      final current = state as HomeLoaded;
      try {
        final freshMargin = await _marginRepo.getMargin();
        final currentToday = current.homeData.today ?? const TodayModel();
        final updatedToday = currentToday.copyWith(margin: freshMargin);
        emit(current.copyWith(
          homeData: current.homeData.copyWith(today: updatedToday),
        ));
      } catch (_) {}
    }
  }

  /// Directly updates today.margin
  void updateTodayMargin(MarginDataModel newMargin) {
    if (state is HomeLoaded) {
      final current = state as HomeLoaded;
      final currentToday = current.homeData.today ?? const TodayModel();
      final updatedToday = currentToday.copyWith(margin: newMargin);
      emit(current.copyWith(
        homeData: current.homeData.copyWith(today: updatedToday),
      ));
    }
  }
}
