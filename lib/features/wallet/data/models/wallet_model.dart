class TransactionModel {
  final int id;
  final double amount;
  final String type; // 'credit', 'debit', 'recharge', 'purchase'
  final String description;
  final DateTime? createdAt;

  const TransactionModel({
    required this.id,
    required this.amount,
    required this.type,
    required this.description,
    this.createdAt,
  });

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      try {
        return DateTime.parse(val.toString());
      } catch (_) {
        return null;
      }
    }

    return TransactionModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      type: json['type']?.toString() ?? 'credit',
      description: json['description']?.toString() ??
          json['title']?.toString() ??
          'عملية مالية',
      createdAt: parseDate(json['created_at'] ?? json['date']),
    );
  }
}

class WalletDataModel {
  final double balance;
  final List<TransactionModel> transactions;

  const WalletDataModel({
    required this.balance,
    this.transactions = const [],
  });

  factory WalletDataModel.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> data =
        json.containsKey('data') && json['data'] is Map<String, dynamic>
            ? json['data'] as Map<String, dynamic>
            : json;

    double balance = (data['balance'] as num?)?.toDouble() ??
        (data['wallet_balance'] as num?)?.toDouble() ??
        0.0;

    List<TransactionModel> txList = [];
    if (data.containsKey('transactions') && data['transactions'] is List) {
      txList = (data['transactions'] as List)
          .map((item) => TransactionModel.fromJson(item as Map<String, dynamic>))
          .toList();
    }

    return WalletDataModel(
      balance: balance,
      transactions: txList,
    );
  }
}

class CardValidationModel {
  final String code;
  final double amount;
  final double balance;
  final double balanceAfter;
  final bool isValid;
  final String? message;

  const CardValidationModel({
    required this.code,
    required this.amount,
    this.balance = 0.0,
    this.balanceAfter = 0.0,
    required this.isValid,
    this.message,
  });

  factory CardValidationModel.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> data =
        json.containsKey('data') && json['data'] is Map<String, dynamic>
            ? json['data'] as Map<String, dynamic>
            : json;

    final amount = (data['amount'] as num?)?.toDouble() ??
        (data['value'] as num?)?.toDouble() ??
        0.0;
    final balance = (data['balance'] as num?)?.toDouble() ?? 0.0;
    final balanceAfter = (data['balance_after'] as num?)?.toDouble() ??
        (balance + amount);

    return CardValidationModel(
      code: data['code']?.toString() ?? '',
      amount: amount,
      balance: balance,
      balanceAfter: balanceAfter,
      isValid: data['valid'] == true ||
          data['is_valid'] == true ||
          data['success'] == true ||
          amount > 0,
      message: data['message']?.toString(),
    );
  }
}
