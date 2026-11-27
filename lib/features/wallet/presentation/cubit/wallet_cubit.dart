import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/models/wallet_model.dart';
import '../../domain/repositories/wallet_repository.dart';

abstract class WalletState {
  const WalletState();
}

class WalletInitial extends WalletState {
  const WalletInitial();
}

class WalletLoading extends WalletState {
  const WalletLoading();
}

class WalletLoaded extends WalletState {
  final WalletDataModel walletData;
  final CardValidationModel? validatedCard;
  final bool isValidating;
  final bool isRecharging;
  final String? successMessage;
  final String? errorMessage;

  const WalletLoaded({
    required this.walletData,
    this.validatedCard,
    this.isValidating = false,
    this.isRecharging = false,
    this.successMessage,
    this.errorMessage,
  });

  WalletLoaded copyWith({
    WalletDataModel? walletData,
    CardValidationModel? validatedCard,
    bool? isValidating,
    bool? isRecharging,
    String? successMessage,
    String? errorMessage,
  }) {
    return WalletLoaded(
      walletData: walletData ?? this.walletData,
      validatedCard: validatedCard,
      isValidating: isValidating ?? this.isValidating,
      isRecharging: isRecharging ?? this.isRecharging,
      successMessage: successMessage,
      errorMessage: errorMessage,
    );
  }
}

class WalletError extends WalletState {
  final String message;
  const WalletError(this.message);
}

class WalletCubit extends Cubit<WalletState> {
  final WalletRepository repository;

  WalletCubit({required this.repository}) : super(const WalletInitial());

  Future<void> fetchWallet() async {
    emit(const WalletLoading());
    try {
      final walletData = await repository.getWalletData();
      emit(WalletLoaded(walletData: walletData));
    } catch (e) {
      emit(WalletError(e.toString()));
    }
  }

  Future<void> validateCard(String code) async {
    if (state is WalletLoaded) {
      final current = state as WalletLoaded;
      emit(current.copyWith(isValidating: true, errorMessage: null));
      try {
        final card = await repository.validateCard(code);
        emit(current.copyWith(
          isValidating: false,
          validatedCard: card,
        ));
      } catch (e) {
        emit(current.copyWith(
          isValidating: false,
          errorMessage: e.toString(),
        ));
      }
    }
  }

  Future<void> rechargeWallet(String code) async {
    if (state is WalletLoaded) {
      final current = state as WalletLoaded;
      emit(current.copyWith(isRecharging: true, errorMessage: null));
      try {
        await repository.rechargeWallet(code);
        final refreshedData = await repository.getWalletData();
        emit(WalletLoaded(
          walletData: refreshedData,
          successMessage: 'تم شحن المحفظة بنجاح!',
        ));
      } catch (e) {
        emit(current.copyWith(
          isRecharging: false,
          errorMessage: e.toString(),
        ));
      }
    }
  }
}
