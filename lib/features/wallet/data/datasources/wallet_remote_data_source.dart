import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_client.dart';
import '../models/wallet_model.dart';

abstract class WalletRemoteDataSource {
  Future<WalletDataModel> getWalletData();
  Future<CardValidationModel> validateCard(String code);
  Future<void> rechargeWallet(String code);
}

class WalletRemoteDataSourceImpl implements WalletRemoteDataSource {
  final ApiClient apiClient;

  WalletRemoteDataSourceImpl({required this.apiClient});

  @override
  Future<WalletDataModel> getWalletData() async {
    final response = await apiClient.get(ApiEndpoints.wallet);
    return WalletDataModel.fromJson(response as Map<String, dynamic>);
  }

  @override
  Future<CardValidationModel> validateCard(String code) async {
    final response = await apiClient.post(
      ApiEndpoints.validateCard,
      data: {'code': code},
    );
    return CardValidationModel.fromJson(response as Map<String, dynamic>);
  }

  @override
  Future<void> rechargeWallet(String code) async {
    await apiClient.post(
      ApiEndpoints.recharge,
      data: {'code': code},
    );
  }
}
