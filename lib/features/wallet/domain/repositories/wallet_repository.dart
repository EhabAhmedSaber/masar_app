import '../../data/models/wallet_model.dart';

abstract class WalletRepository {
  Future<WalletDataModel> getWalletData();
  Future<CardValidationModel> validateCard(String code);
  Future<void> rechargeWallet(String code);
}
