class User {
  final int id;
  final String name;
  final String phone;
  final String? email;
  final int? gradeLevelId;
  final String? gradeLevelName;
  final double walletBalance;

  const User({
    required this.id,
    required this.name,
    required this.phone,
    this.email,
    this.gradeLevelId,
    this.gradeLevelName,
    this.walletBalance = 0.0,
  });
}
