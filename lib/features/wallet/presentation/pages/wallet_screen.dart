import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/masar_button.dart';
import '../../../../core/widgets/masar_card.dart';
import '../../../../core/widgets/masar_empty_widget.dart';
import '../../../../core/widgets/masar_error_widget.dart';
import '../../../../core/widgets/masar_shimmer.dart';
import '../../../../core/widgets/masar_text_field.dart';
import '../cubit/wallet_cubit.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final TextEditingController _codeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<WalletCubit>().fetchWallet();
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _showRechargeBottomSheet() {
    _codeController.clear();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return BlocProvider.value(
          value: context.read<WalletCubit>(),
          child: BlocConsumer<WalletCubit, WalletState>(
            listener: (ctx, state) {
              if (state is WalletLoaded && state.successMessage != null) {
                Navigator.of(ctx).pop();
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
              }
            },
            builder: (ctx, state) {
              final validatedCard =
                  state is WalletLoaded ? state.validatedCard : null;
              final isValidating =
                  state is WalletLoaded ? state.isValidating : false;
              final isRecharging =
                  state is WalletLoaded ? state.isRecharging : false;
              final errorMsg =
                  state is WalletLoaded ? state.errorMessage : null;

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
                        AppStrings.rechargeWallet,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'أدخل كود الكارت المطبوع لشحن رصيدك (مثال: MID200)',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 20),

                      MasarTextField(
                        controller: _codeController,
                        label: AppStrings.rechargeCode,
                        hint: AppStrings.rechargeCodeHint,
                        prefixIcon: Icons.confirmation_number_outlined,
                      ),
                      const SizedBox(height: 12),

                      if (errorMsg != null) ...[
                        Text(
                          errorMsg,
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 12,
                            color: AppColors.error,
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],

                      if (validatedCard != null) ...[
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.successSurface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.success),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'قيمة كارت الشحن:',
                                    style: TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.success,
                                    ),
                                  ),
                                  Text(
                                    '+${validatedCard.amount.toInt()} ${AppStrings.currency}',
                                    style: const TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.success,
                                    ),
                                  ),
                                ],
                              ),
                              if (validatedCard.balanceAfter > 0) ...[
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'الرصيد بعد الشحن:',
                                      style: TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    Text(
                                      '${validatedCard.balanceAfter.toInt()} ${AppStrings.currency}',
                                      style: const TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      Row(
                        children: [
                          Expanded(
                            child: MasarButton(
                              text: AppStrings.validateCode,
                              variant: MasarButtonVariant.outlined,
                              isLoading: isValidating,
                              onPressed: () {
                                final code = _codeController.text.trim();
                                if (code.isNotEmpty) {
                                  context.read<WalletCubit>().validateCard(code);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: MasarButton(
                              text: AppStrings.confirmRecharge,
                              isLoading: isRecharging,
                              onPressed: () {
                                final code = _codeController.text.trim();
                                if (code.isNotEmpty) {
                                  context
                                      .read<WalletCubit>()
                                      .rechargeWallet(code);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(AppStrings.tabWallet),
        automaticallyImplyLeading: false,
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => context.read<WalletCubit>().fetchWallet(),
        child: BlocBuilder<WalletCubit, WalletState>(
          builder: (context, state) {
            if (state is WalletLoading) {
              return _buildLoading();
            } else if (state is WalletError) {
              return MasarErrorWidget(
                message: state.message,
                onRetry: () => context.read<WalletCubit>().fetchWallet(),
              );
            } else if (state is WalletLoaded) {
              final walletData = state.walletData;

              return SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Balance Banner Card
                    MasarCard(
                      gradient: AppColors.primaryGradient,
                      borderRadius: 22,
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: const [
                              Text(
                                AppStrings.currentBalance,
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 14,
                                  color: AppColors.textWhite,
                                ),
                              ),
                              Icon(
                                Icons.account_balance_wallet_rounded,
                                color: AppColors.textWhite,
                                size: 28,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '${walletData.balance.toStringAsFixed(2)} ${AppStrings.currency}',
                            style: const TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textWhite,
                            ),
                          ),
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.surface,
                              foregroundColor: AppColors.primary,
                              elevation: 0,
                              minimumSize: const Size(double.infinity, 44),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(Icons.add_card_rounded, size: 20),
                            label: const Text(
                              AppStrings.rechargeWallet,
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            onPressed: _showRechargeBottomSheet,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 26),

                    // Transactions History Header
                    const Text(
                      AppStrings.transactionsHistory,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Transactions List
                    if (walletData.transactions.isEmpty) ...[
                      MasarEmptyWidget(
                        title: 'لا توجد معاملات سابقة',
                        subtitle: 'ستظهر هنا كافة عمليات الشحن والاشتراك بالكورسات',
                      ),
                    ] else ...[
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: walletData.transactions.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final tx = walletData.transactions[index];
                          final isCredit = tx.type == 'credit' ||
                              tx.type == 'recharge' ||
                              tx.amount > 0;

                          return MasarCard(
                            borderRadius: 14,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: isCredit
                                        ? AppColors.successSurface
                                        : AppColors.errorSurface,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    isCredit
                                        ? Icons.arrow_downward_rounded
                                        : Icons.arrow_upward_rounded,
                                    color: isCredit
                                        ? AppColors.success
                                        : AppColors.error,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        tx.description,
                                        style: const TextStyle(
                                          fontFamily: 'Cairo',
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      if (tx.createdAt != null)
                                        Text(
                                          '${tx.createdAt!.year}-${tx.createdAt!.month.toString().padLeft(2, '0')}-${tx.createdAt!.day.toString().padLeft(2, '0')}',
                                          style: const TextStyle(
                                            fontFamily: 'Cairo',
                                            fontSize: 11,
                                            color: AppColors.textTertiary,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '${isCredit ? '+' : '-'}${tx.amount.abs().toInt()} ${AppStrings.currency}',
                                  style: TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: isCredit
                                        ? AppColors.success
                                        : AppColors.error,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              );
            }
            return const SizedBox();
          },
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: const [
          MasarShimmer(width: double.infinity, height: 180, borderRadius: 22),
          SizedBox(height: 24),
          MasarShimmer(width: 160, height: 24, borderRadius: 8),
          SizedBox(height: 14),
          MasarShimmer(width: double.infinity, height: 64, borderRadius: 14),
          SizedBox(height: 10),
          MasarShimmer(width: double.infinity, height: 64, borderRadius: 14),
        ],
      ),
    );
  }
}
