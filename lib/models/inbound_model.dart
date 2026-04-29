import '../core/constants/db_constants.dart';

class InboundModel {
  final int? id; // Nullable because ID is auto-generated
  final int supplierId; // Foreign Key to Suppliers table
  final String date; // Stored as 'YYYY-MM-DD'
  final double totalManfBill; // Total manufacturing cash debt
  
  // List of products associated with this inbound shipment.
  // Type will be updated to List<ProductModel> after product_model.dart is created.
  final List<dynamic>? products; 

  InboundModel({
    this.id,
    required this.supplierId,
    required this.date,
    required this.totalManfBill,
    this.products,
  });

  /// Creates an InboundModel from a database Map
  factory InboundModel.fromMap(Map<String, dynamic> map) {
    return InboundModel(
      id: map[DbConstants.colInboundId] as int?,
      supplierId: map[DbConstants.colSupplierId] as int,
      date: map[DbConstants.colInboundDate] as String,
      totalManfBill: map[DbConstants.colInboundTotalManfBill] as double,
      // Note: Products are usually fetched separately via a join or a separate query
      products: null, 
    );
  }

  /// Converts to a Map for database insertion (Inbound table only)
  Map<String, dynamic> toMap() {
    return {
      DbConstants.colInboundId: id,
      DbConstants.colSupplierId: supplierId,
      DbConstants.colInboundDate: date,
      DbConstants.colInboundTotalManfBill: totalManfBill,
    };
  }

  InboundModel copyWith({
    int? id,
    int? supplierId,
    String? date,
    double? totalManfBill,
    List<dynamic>? products,
  }) {
    return InboundModel(
      id: id ?? this.id,
      supplierId: supplierId ?? this.supplierId,
      date: date ?? this.date,
      totalManfBill: totalManfBill ?? this.totalManfBill,
      products: products ?? this.products,
    );
  }

  @override
  String toString() {
    return 'InboundModel{id: $id, supplierId: $supplierId, date: $date, totalManfBill: $totalManfBill}';
  }
}