import '../core/constants/db_constants.dart';

class CashSettlementModel {
  final int? id;
  final int supplierId; // Foreign Key to Suppliers
  final int inboundId; // Foreign Key to Inbounds (links payment to specific debt)
  final double amount; // Cash amount paid
  final String date;

  CashSettlementModel({
    this.id,
    required this.supplierId,
    required this.inboundId,
    required this.amount,
    required this.date,
  });

  factory CashSettlementModel.fromMap(Map<String, dynamic> map) {
    return CashSettlementModel(
      id: map[DbConstants.colCashSettlementId] as int?,
      supplierId: map[DbConstants.colSupplierId] as int,
      inboundId: map[DbConstants.colInboundId] as int,
      amount: map[DbConstants.colCashAmount] as double,
      date: map[DbConstants.colInboundDate] as String, // Note: using the col for date from schema
    );
  }

  Map<String, dynamic> toMap() {
    return {
      DbConstants.colCashSettlementId: id,
      DbConstants.colSupplierId: supplierId,
      DbConstants.colInboundId: inboundId,
      DbConstants.colCashAmount: amount,
      DbConstants.colInboundDate: date,
    };
  }

  CashSettlementModel copyWith({
    int? id,
    int? supplierId,
    int? inboundId,
    double? amount,
    String? date,
  }) {
    return CashSettlementModel(
      id: id ?? this.id,
      supplierId: supplierId ?? this.supplierId,
      inboundId: inboundId ?? this.inboundId,
      amount: amount ?? this.amount,
      date: date ?? this.date,
    );
  }

  @override
  String toString() {
    return 'CashSettlementModel{id: $id, supplierId: $supplierId, inboundId: $inboundId, amount: $amount}';
  }
}