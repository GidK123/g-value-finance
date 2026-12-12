class AccountModel {
  const AccountModel({
    this.id = '',
    required this.accountNumber,
    required this.name,
    required this.type,
    required this.balancePesewas,
    required this.status,
    required this.branch,
  });

  final String id;
  final String accountNumber;
  final String name;
  final String type;
  final int balancePesewas;
  final String status;
  final String branch;

  String get balanceGhs =>
      'GH₵ ${(balancePesewas / 100).toStringAsFixed(2)}';

  factory AccountModel.fromMap(Map<String, dynamic> map) {
    return AccountModel(
      id: map['_id']?.toString() ?? '',
      accountNumber: map['accountNumber']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      type: map['type']?.toString() ?? '',
      balancePesewas: (map['balancePesewas'] as num?)?.toInt() ?? 0,
      status: map['status']?.toString() ?? 'Active',
      branch: map['branch']?.toString() ?? '',
    );
  }
}
