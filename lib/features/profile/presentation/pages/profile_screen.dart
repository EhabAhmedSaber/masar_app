import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/masar_badge.dart';
import '../../../../core/widgets/masar_button.dart';
import '../../../../core/widgets/masar_card.dart';
import '../../../../core/widgets/masar_error_widget.dart';
import '../../../../core/widgets/masar_shimmer.dart';
import '../../../../core/widgets/masar_text_field.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../cubit/profile_cubit.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    context.read<ProfileCubit>().fetchProfile();
  }

  void _showEditProfileBottomSheet(dynamic user) {
    final authState = context.read<AuthCubit>().state;
    final fallbackUser = authState is Authenticated ? authState.user : null;

    final initialName = (user.name != null && user.name.toString().trim().isNotEmpty)
        ? user.name.toString()
        : (fallbackUser?.name ?? '');
    final initialPhone = (user.phone != null && user.phone.toString().trim().isNotEmpty)
        ? user.phone.toString()
        : (fallbackUser?.phone ?? '');
    final initialEmail = (user.email != null && user.email.toString().trim().isNotEmpty)
        ? user.email.toString()
        : (fallbackUser?.email ?? '');

    final nameCtrl = TextEditingController(text: initialName);
    final emailCtrl = TextEditingController(text: initialEmail);
    final phoneCtrl = TextEditingController(text: initialPhone);

    int selectedGrade = 1;
    if (user.gradeLevelId == 101 || user.gradeLevelName == 'الصف الأول الثانوي') {
      selectedGrade = 101;
    } else if (user.gradeLevelId == 102 || user.gradeLevelName == 'الصف الثاني الثانوي') {
      selectedGrade = 102;
    } else {
      selectedGrade = 1;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bContext) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
                top: 24,
                left: 20,
                right: 20,
              ),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 48,
                        height: 5,
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      AppStrings.editProfile,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    MasarTextField(
                      controller: nameCtrl,
                      label: AppStrings.fullName,
                    ),
                    const SizedBox(height: 12),
                    MasarTextField(
                      controller: phoneCtrl,
                      label: AppStrings.phone,
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 12),
                    MasarTextField(
                      controller: emailCtrl,
                      label: AppStrings.email,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          AppStrings.gradeLevel,
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<int>(
                              value: selectedGrade,
                              isExpanded: true,
                              items: const [
                                DropdownMenuItem(value: 101, child: Text('الصف الأول الثانوي')),
                                DropdownMenuItem(value: 102, child: Text('الصف الثاني الثانوي')),
                                DropdownMenuItem(value: 1, child: Text('الصف الثالث الثانوي')),
                              ],
                              onChanged: (val) {
                                if (val != null) {
                                  setModalState(() {
                                    selectedGrade = val;
                                  });
                                }
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    MasarButton(
                      text: 'حفظ التعديلات',
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        String gradeName = 'الصف الثالث الثانوي';
                        if (selectedGrade == 101) gradeName = 'الصف الأول الثانوي';
                        if (selectedGrade == 102) gradeName = 'الصف الثاني الثانوي';
                        context.read<ProfileCubit>().updateProfile(
                              name: nameCtrl.text.trim(),
                              email: emailCtrl.text.trim(),
                              phone: phoneCtrl.text.trim(),
                              gradeLevelId: selectedGrade,
                              gradeLevelName: gradeName,
                            );
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showChangePasswordDialog() {
    final curPassCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();
    final confPassCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          AppStrings.changePasswordTitle,
          textAlign: TextAlign.center,
          style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              MasarTextField(
                controller: curPassCtrl,
                label: AppStrings.currentPassword,
                isPassword: true,
              ),
              const SizedBox(height: 12),
              MasarTextField(
                controller: newPassCtrl,
                label: AppStrings.newPassword,
                isPassword: true,
              ),
              const SizedBox(height: 12),
              MasarTextField(
                controller: confPassCtrl,
                label: AppStrings.confirmPassword,
                isPassword: true,
              ),
            ],
          ),
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('إلغاء',
                      style: TextStyle(
                          fontFamily: 'Cairo', color: AppColors.textSecondary)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: MasarButton(
                  text: 'تغيير',
                  height: 42,
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    context.read<ProfileCubit>().changePassword(
                          currentPassword: curPassCtrl.text,
                          newPassword: newPassCtrl.text,
                          confirmPassword: confPassCtrl.text,
                        );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          AppStrings.logout,
          textAlign: TextAlign.center,
          style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold),
        ),
        content: const Text(
          AppStrings.logoutConfirm,
          textAlign: TextAlign.center,
          style: TextStyle(fontFamily: 'Cairo', fontSize: 13),
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('إلغاء',
                      style: TextStyle(
                          fontFamily: 'Cairo', color: AppColors.textSecondary)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: MasarButton(
                  text: 'تأكيد الخروج',
                  variant: MasarButtonVariant.danger,
                  height: 42,
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    context.read<AuthCubit>().logout();
                    context.go('/login');
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(AppStrings.tabProfile),
        automaticallyImplyLeading: false,
      ),
      body: BlocConsumer<ProfileCubit, ProfileState>(
        listener: (context, state) {
          if (state is ProfileLoaded) {
            if (state.successMessage != null) {
              context.read<AuthCubit>().updateUser(state.user);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    state.successMessage!,
                    style: const TextStyle(fontFamily: 'Cairo'),
                  ),
                  backgroundColor: AppColors.success,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            } else if (state.errorMessage != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    state.errorMessage!,
                    style: const TextStyle(fontFamily: 'Cairo'),
                  ),
                  backgroundColor: AppColors.error,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          }
        },
        builder: (context, state) {
          if (state is ProfileLoading) {
            return _buildLoading();
          } else if (state is ProfileError) {
            return MasarErrorWidget(
              message: state.message,
              onRetry: () => context.read<ProfileCubit>().fetchProfile(),
            );
          } else if (state is ProfileLoaded) {
            final authState = context.read<AuthCubit>().state;
            final fallbackUser = authState is Authenticated ? authState.user : null;
            final user = state.user;

            final displayName = user.name.trim().isNotEmpty
                ? user.name
                : (fallbackUser?.name.trim().isNotEmpty == true
                    ? fallbackUser!.name
                    : 'طالب مسار');
            final displayPhone = user.phone.trim().isNotEmpty
                ? user.phone
                : (fallbackUser?.phone ?? '');
            final displayGrade = user.gradeLevelName ??
                fallbackUser?.gradeLevelName ??
                (user.gradeLevelId == 1 ? 'الصف الثالث الثانوي' : null);

            return SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  // Profile Header Card
                  MasarCard(
                    padding: const EdgeInsets.all(20),
                    borderRadius: 20,
                    child: Column(
                      children: [
                        Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(
                            gradient: AppColors.primaryGradient,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.primarySurface,
                              width: 3,
                            ),
                          ),
                          child: const Icon(
                            Icons.person_rounded,
                            size: 44,
                            color: AppColors.textWhite,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          displayName,
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (displayPhone.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            displayPhone,
                            style: const TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (displayGrade != null)
                              MasarBadge(
                                text: displayGrade,
                                variant: MasarBadgeVariant.primary,
                              ),
                            const SizedBox(width: 8),
                            MasarBadge(
                              text:
                                  'الرصيد: ${user.walletBalance.toInt()} ${AppStrings.currency}',
                              variant: MasarBadgeVariant.accent,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Menu Options
                  MasarCard(
                    padding: EdgeInsets.zero,
                    borderRadius: 18,
                    child: Column(
                      children: [
                        _buildMenuItem(
                          icon: Icons.edit_note_rounded,
                          title: AppStrings.editProfile,
                          onTap: () => _showEditProfileBottomSheet(user),
                        ),
                        const Divider(height: 1, color: AppColors.border),
                        _buildMenuItem(
                          icon: Icons.history_edu_rounded,
                          title: AppStrings.myGrades,
                          onTap: () => context.push('/grades'),
                        ),
                        const Divider(height: 1, color: AppColors.border),
                        _buildMenuItem(
                          icon: Icons.lock_reset_rounded,
                          title: AppStrings.changePasswordTitle,
                          onTap: _showChangePasswordDialog,
                        ),
                        const Divider(height: 1, color: AppColors.border),
                        _buildMenuItem(
                          icon: Icons.notifications_none_rounded,
                          title: 'الإشعارات',
                          onTap: () => context.push('/notifications'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Logout Card
                  MasarCard(
                    padding: EdgeInsets.zero,
                    borderRadius: 16,
                    child: _buildMenuItem(
                      icon: Icons.logout_rounded,
                      title: AppStrings.logout,
                      textColor: AppColors.error,
                      iconColor: AppColors.error,
                      onTap: _showLogoutDialog,
                    ),
                  ),
                ],
              ),
            );
          }
          return const SizedBox();
        },
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color textColor = AppColors.textPrimary,
    Color iconColor = AppColors.primary,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: iconColor.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 20, color: iconColor),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
      trailing: const Icon(
        Icons.arrow_forward_ios_rounded,
        size: 14,
        color: AppColors.textTertiary,
      ),
    );
  }

  Widget _buildLoading() {
    return Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: const [
          MasarShimmer(width: double.infinity, height: 180, borderRadius: 20),
          SizedBox(height: 20),
          MasarShimmer(width: double.infinity, height: 200, borderRadius: 18),
        ],
      ),
    );
  }
}
