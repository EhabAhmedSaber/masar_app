import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/masar_card.dart';
import '../../../../core/widgets/masar_empty_widget.dart';
import '../../../../core/widgets/masar_error_widget.dart';
import '../../../../core/widgets/masar_shimmer.dart';
import 'package:masar_app/features/notifications/data/models/notification_model.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<NotificationsCubit>().fetchNotifications();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('الإشعارات'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: BlocBuilder<NotificationsCubit, NotificationsState>(
        builder: (context, state) {
          if (state is NotificationsLoading) {
            return _buildLoading();
          } else if (state is NotificationsError) {
            return MasarErrorWidget(
              message: state.message,
              onRetry: () =>
                  context.read<NotificationsCubit>().fetchNotifications(),
            );
          } else if (state is NotificationsLoaded) {
            if (state.notifications.isEmpty) {
              return const MasarEmptyWidget(
                title: 'لا توجد إشعارات حالياً',
                subtitle: 'سنوافيك بأحدث التحديثات ومواعيد الامتحانات فور توفرها',
                icon: Icons.notifications_off_outlined,
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(18),
              itemCount: state.notifications.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final notification = state.notifications[index];

                return MasarCard(
                  onTap: () {
                    if (!notification.isRead) {
                      context
                          .read<NotificationsCubit>()
                          .markAsRead(notification.id);
                    }
                  },
                  borderRadius: 14,
                  padding: const EdgeInsets.all(14),
                  color: notification.isRead
                      ? AppColors.surface
                      : AppColors.primarySurface.withOpacity(0.4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: notification.isRead
                              ? AppColors.surfaceVariant
                              : AppColors.primarySurface,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.notifications_rounded,
                          size: 20,
                          color: notification.isRead
                              ? AppColors.textTertiary
                              : AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              notification.title,
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 14,
                                fontWeight: notification.isRead
                                    ? FontWeight.w600
                                    : FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              notification.message,
                              style: const TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 13,
                                color: AppColors.textSecondary,
                                height: 1.4,
                              ),
                            ),
                            if (notification.createdAt != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                '${notification.createdAt!.year}-${notification.createdAt!.month.toString().padLeft(2, '0')}-${notification.createdAt!.day.toString().padLeft(2, '0')}',
                                style: const TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 11,
                                  color: AppColors.textTertiary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (!notification.isRead)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                );
              },
            );
          }
          return const SizedBox();
        },
      ),
    );
  }

  Widget _buildLoading() {
    return ListView.separated(
      padding: const EdgeInsets.all(18),
      itemCount: 5,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, __) =>
          const MasarShimmer(width: double.infinity, height: 75, borderRadius: 14),
    );
  }
}
