import '../core/constants/db_constants.dart';

class UsedGoldPurchaseModel {
  final int? id;
  final String sellerName;
  final double weight; // Weight of the 730 gold
  final double price730AtPurchase; // Price per gram of 730 gold at the time
  final double totalCashPaid; // Cash given to the seller
  final String status; // 'In-Store' or 'SentToSupplier'

  UsedGoldPurchaseModel({
    this.id,
    required this.sellerName,
    required this.weight,
    required this.price730AtPurchase,
    required this.totalCashPaid,
    required this.status,
  });

  factory UsedGoldPurchaseModel.fromMap(Map<String, dynamic> map) {
    return UsedGoldPurchaseModel(
      id: map[DbConstants.colUGId] as int?,
      sellerName: map[DbConstants.colSellerName] as String,
      weight: map[DbConstants.colUGWeight] as double,
      price730AtPurchase: map[DbConstants.colPrice730AtPurchase] as double,
      totalCashPaid: map[DbConstants.colUGTotalCashPaid] as double,
      status: map[DbConstants.colUGStatus] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      DbConstants.colUGId: id,
      DbConstants.colSellerName: sellerName,
      DbConstants.colUGWeight: weight,
      DbConstants.colPrice730AtPurchase: price730AtPurchase,
      DbConstants.colUGTotalCashPaid: totalCashPaid,
      DbConstants.colUGStatus: status,
    };
  }

  UsedGoldPurchaseModel copyWith({
    int? id,
    String? sellerName,
    double? weight,
    double? price730AtPurchase,
    double? totalCashPaid,
    String? status,
  }) {
    return UsedGoldPurchaseModel(
      id: id ?? this.id,
      sellerName: sellerName ?? this.sellerName,
      weight: weight ?? this.weight,
      price730AtPurchase: price730AtPurchase ?? this.price730AtPurchase,
      totalCashPaid: totalCashPaid ?? this.totalCashPaid,
      status: status ?? this.status,
    );
  }

  @override
  String toString() {
    return 'UsedGoldPurchaseModel{id: $id, sellerName: $sellerName, weight: $weight, status: $status}';
  }
}