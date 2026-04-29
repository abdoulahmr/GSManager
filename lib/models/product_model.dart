import '../core/constants/db_constants.dart';

class ProductModel {
  final int? id; // Nullable because ID is auto-generated
  final int inboundId; // Foreign Key to Inbounds table
  final String name;
  final double weight;
  final int karat; // 750 or 705
  final double manfCost;
  final String status; // Available, Sold, Multi-Payment

  ProductModel({
    this.id,
    required this.inboundId,
    required this.name,
    required this.weight,
    required this.karat,
    required this.manfCost,
    required this.status,
  });

  /// Creates a ProductModel from a database Map
  factory ProductModel.fromMap(Map<String, dynamic> map) {
    return ProductModel(
      id: map[DbConstants.colProductId] as int?,
      inboundId: map[DbConstants.colInboundId] as int,
      name: map[DbConstants.colProductName] as String,
      weight: map[DbConstants.colProductWeight] as double,
      karat: map[DbConstants.colProductKarat] as int,
      manfCost: map[DbConstants.colProductManfCost] as double,
      status: map[DbConstants.colProductStatus] as String,
    );
  }

  /// Converts to a Map for database insertion
  Map<String, dynamic> toMap() {
    return {
      DbConstants.colProductId: id,
      DbConstants.colInboundId: inboundId,
      DbConstants.colProductName: name,
      DbConstants.colProductWeight: weight,
      DbConstants.colProductKarat: karat,
      DbConstants.colProductManfCost: manfCost,
      DbConstants.colProductStatus: status,
    };
  }

  /// Creates a copy with modified fields
  ProductModel copyWith({
    int? id,
    int? inboundId,
    String? name,
    double? weight,
    int? karat,
    double? manfCost,
    String? status,
  }) {
    return ProductModel(
      id: id ?? this.id,
      inboundId: inboundId ?? this.inboundId,
      name: name ?? this.name,
      weight: weight ?? this.weight,
      karat: karat ?? this.karat,
      manfCost: manfCost ?? this.manfCost,
      status: status ?? this.status,
    );
  }

  @override
  String toString() {
    return 'ProductModel{id: $id, name: $name, weight: $weight, karat: $karat, status: $status}';
  }
}