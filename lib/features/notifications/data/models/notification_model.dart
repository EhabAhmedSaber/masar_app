import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_client.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class NotificationModel {
  final int id;
  final String title;
  final String message;
  final bool isRead;
  final DateTime? createdAt;

  const NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    this.isRead = false,
    this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      title: json['title']?.toString() ?? 'إشعار جديد',
      message: json['message']?.toString() ?? json['body']?.toString() ?? '',
      isRead: json['is_read'] == true ||
          json['read_at'] != null ||
          json['read'] == 1,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  NotificationModel copyWith({bool? isRead}) {
    return NotificationModel(
      id: id,
      title: title,
      message: message,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }
}

// Notifications Cubit
abstract class NotificationsState {
  const NotificationsState();
}

class NotificationsLoading extends NotificationsState {
  const NotificationsLoading();
}

class NotificationsLoaded extends NotificationsState {
  final List<NotificationModel> notifications;
  const NotificationsLoaded(this.notifications);
}

class NotificationsError extends NotificationsState {
  final String message;
  const NotificationsError(this.message);
}

class NotificationsCubit extends Cubit<NotificationsState> {
  final ApiClient apiClient;

  NotificationsCubit({required this.apiClient})
      : super(const NotificationsLoading());

  Future<void> fetchNotifications() async {
    emit(const NotificationsLoading());
    try {
      final response = await apiClient.get(ApiEndpoints.notifications);
      final list = response is List
          ? response
          : (response is Map && response['data'] is List
              ? response['data'] as List
              : []);
      final notifications = list
          .map((item) =>
              NotificationModel.fromJson(item as Map<String, dynamic>))
          .toList();
      emit(NotificationsLoaded(notifications));
    } catch (e) {
      emit(NotificationsError('تعذر تحميل الإشعارات: $e'));
    }
  }

  Future<void> markAsRead(int id) async {
    if (state is NotificationsLoaded) {
      final currentList = (state as NotificationsLoaded).notifications;
      try {
        await apiClient.post(ApiEndpoints.markNotificationRead(id));
        final updated = currentList.map((n) {
          if (n.id == id) return n.copyWith(isRead: true);
          return n;
        }).toList();
        emit(NotificationsLoaded(updated));
      } catch (_) {}
    }
  }
}
