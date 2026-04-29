import '../core/constants/db_constants.dart';

class PriceLogModel {
  final int? id;
  final String date;
  final int karat; // e.g., 750, 705, 730
  final double price; // Price per gram

  PriceLogModel({
    this.id,
    required this.date,
    required this.karat,
    required this.price,
  });

  factory PriceLogModel.fromMap(Map<String, dynamic> map) {
    return PriceLogModel(
      id: map[DbConstants.colPriceLogId] as int?,
      date: map[DbConstants.colPriceLogDate] as String,
      karat: map[DbConstants.colPriceLogKarat] as int,
      price: map[DbConstants.colPriceLogPrice] as double,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      DbConstants.colPriceLogId: id,
      DbConstants.colPriceLogDate: date,
      DbConstants.colPriceLogKarat: karat,
      DbConstants.colPriceLogPrice: price,
    };
  }

  PriceLogModel copyWith({
    int? id,
    String? date,
    int? karat,
    double? price,
  }) {
    return PriceLogModel(
      id: id ?? this.id,
      date: date ?? this.date,
      karat: karat ?? this.karat,
      price: price ?? this.price,
    );
  }

  @override
  String toString() {
    return 'PriceLogModel{id: $id, date: $date, karat: $karat, price: $price}';
  }
}