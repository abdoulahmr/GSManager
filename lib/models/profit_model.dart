import '../core/constants/db_constants.dart';

class ProfitModel {
  final int? id;
  final String date;
  final double totalSalesRevenue;
  final double totalManfCostsPaid;
  final double goldSpreadProfit;
  final double netProfit;

  ProfitModel({
    this.id,
    required this.date,
    required this.totalSalesRevenue,
    required this.totalManfCostsPaid,
    required this.goldSpreadProfit,
    required this.netProfit,
  });

  factory ProfitModel.fromMap(Map<String, dynamic> map) {
    return ProfitModel(
      id: map[DbConstants.colProfitId] as int?,
      date: map[DbConstants.colProfitDate] as String,
      totalSalesRevenue: map[DbConstants.colTotalSalesRevenue] as double,
      totalManfCostsPaid: map[DbConstants.colTotalManfCostsPaid] as double,
      goldSpreadProfit: map[DbConstants.colGoldSpreadProfit] as double,
      netProfit: map[DbConstants.colNetProfit] as double,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      DbConstants.colProfitId: id,
      DbConstants.colProfitDate: date,
      DbConstants.colTotalSalesRevenue: totalSalesRevenue,
      DbConstants.colTotalManfCostsPaid: totalManfCostsPaid,
      DbConstants.colGoldSpreadProfit: goldSpreadProfit,
      DbConstants.colNetProfit: netProfit,
    };
  }

  ProfitModel copyWith({
    int? id,
    String? date,
    double? totalSalesRevenue,
    double? totalManfCostsPaid,
    double? goldSpreadProfit,
    double? netProfit,
  }) {
    return ProfitModel(
      id: id ?? this.id,
      date: date ?? this.date,
      totalSalesRevenue: totalSalesRevenue ?? this.totalSalesRevenue,
      totalManfCostsPaid: totalManfCostsPaid ?? this.totalManfCostsPaid,
      goldSpreadProfit: goldSpreadProfit ?? this.goldSpreadProfit,
      netProfit: netProfit ?? this.netProfit,
    );
  }

  @override
  String toString() {
    return 'ProfitModel{id: $id, date: $date, netProfit: $netProfit}';
  }
}