import '../core/constants/db_constants.dart';

class SaleModel {
  final int? id;
  final int productId; // Foreign Key to Products
  final String customerName;
  final String? customerPhone;
  final String saleDate;
  final double goldPriceAtSale; // Price per gram at the moment of sale
  final double totalAmount;
  final double amountPaid;
  final double balance; // Calculated as TotalAmount - AmountPaid

  SaleModel({
    this.id,
    required this.productId,
    required this.customerName,
    this.customerPhone,
    required this.saleDate,
    required this.goldPriceAtSale,
    required this.totalAmount,
    required this.amountPaid,
    required this.balance,
  });

  factory SaleModel.fromMap(Map<String, dynamic> map) {
    return SaleModel(
      id: map[DbConstants.colSaleId] as int?,
      productId: map[DbConstants.colProductId] as int,
      customerName: map[DbConstants.colCustomerName] as String,
      customerPhone: map[DbConstants.colCustomerPhone] as String?,
      saleDate: map[DbConstants.colSaleDate] as String,
      goldPriceAtSale: map[DbConstants.colGoldPriceAtSale] as double,
      totalAmount: map[DbConstants.colTotalAmount] as double,
      amountPaid: map[DbConstants.colAmountPaid] as double,
      balance: map[DbConstants.colBalance] as double,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      DbConstants.colSaleId: id,
      DbConstants.colProductId: productId,
      DbConstants.colCustomerName: customerName,
      DbConstants.colCustomerPhone: customerPhone,
      DbConstants.colSaleDate: saleDate,
      DbConstants.colGoldPriceAtSale: goldPriceAtSale,
      DbConstants.colTotalAmount: totalAmount,
      DbConstants.colAmountPaid: amountPaid,
      DbConstants.colBalance: balance,
    };
  }

  SaleModel copyWith({
    int? id,
    int? productId,
    String? customerName,
    String? customerPhone,
    String? saleDate,
    double? goldPriceAtSale,
    double? totalAmount,
    double? amountPaid,
    double? balance,
  }) {
    return SaleModel(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      saleDate: saleDate ?? this.saleDate,
      goldPriceAtSale: goldPriceAtSale ?? this.goldPriceAtSale,
      totalAmount: totalAmount ?? this.totalAmount,
      amountPaid: amountPaid ?? this.amountPaid,
      balance: balance ?? this.balance,
    );
  }

  @override
  String toString() {
    return 'SaleModel{id: $id, customerName: $customerName, totalAmount: $totalAmount, balance: $balance}';
  }
}