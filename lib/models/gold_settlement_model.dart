import '../core/constants/db_constants.dart';

class GoldSettlementModel {
  final int? id;
  final int supplierId; // Foreign Key to Suppliers
  final String date;
  final double rawWeightSent; // Weight of 730 gold sent from the store
  final double supplierCreditedWeight; // Weight of 750/705 credited towards debt
  final int targetKarat; // The karat of the debt being cleared (750 or 705)

  GoldSettlementModel({
    this.id,
    required this.supplierId,
    required this.date,
    required this.rawWeightSent,
    required this.supplierCreditedWeight,
    required this.targetKarat,
  });

  factory GoldSettlementModel.fromMap(Map<String, dynamic> map) {
    return GoldSettlementModel(
      id: map[DbConstants.colSettlementId] as int?,
      supplierId: map[DbConstants.colSupplierId] as int,
      date: map[DbConstants.colSettlementDate] as String,
      rawWeightSent: map[DbConstants.colRawWeightSent] as double,
      supplierCreditedWeight: map[DbConstants.colSupplierCreditedWeight] as double,
      targetKarat: map[DbConstants.colTargetKarat] as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      DbConstants.colSettlementId: id,
      DbConstants.colSupplierId: supplierId,
      DbConstants.colSettlementDate: date,
      DbConstants.colRawWeightSent: rawWeightSent,
      DbConstants.colSupplierCreditedWeight: supplierCreditedWeight,
      DbConstants.colTargetKarat: targetKarat,
    };
  }

  GoldSettlementModel copyWith({
    int? id,
    int? supplierId,
    String? date,
    double? rawWeightSent,
    double? supplierCreditedWeight,
    int? targetKarat,
  }) {
    return GoldSettlementModel(
      id: id ?? this.id,
      supplierId: supplierId ?? this.supplierId,
      date: date ?? this.date,
      rawWeightSent: rawWeightSent ?? this.rawWeightSent,
      supplierCreditedWeight: supplierCreditedWeight ?? this.supplierCreditedWeight,
      targetKarat: targetKarat ?? this.targetKarat,
    );
  }

  @override
  String toString() {
    return 'GoldSettlementModel{id: $id, supplierId: $supplierId, rawWeightSent: $rawWeightSent, credited: $supplierCreditedWeight, karat: $targetKarat}';
  }
}