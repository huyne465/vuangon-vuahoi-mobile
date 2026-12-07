import '../../domain/entities/revenue.dart';

/// [Revenue] as `GET /store/:id/revenue` returns it.
class RevenueModel extends Revenue {
  const RevenueModel({
    required super.from,
    required super.to,
    required super.tickets,
    required super.bags,
    required super.grossVnd,
    required super.commissionBps,
    required super.sellerPayableVnd,
    required super.paidOutVnd,
    required super.availableVnd,
  });

  factory RevenueModel.fromJson(Map<String, dynamic> j) {
    final sales = j['sales'] as Map<String, dynamic>;
    final online = j['online'] as Map<String, dynamic>;
    return RevenueModel(
      from: j['from'] as String,
      to: j['to'] as String,
      tickets: sales['tickets'] as int,
      bags: sales['bags'] as int,
      grossVnd: sales['grossVnd'] as int,
      commissionBps: j['commissionBps'] as int,
      sellerPayableVnd: online['sellerPayableVnd'] as int,
      paidOutVnd: online['paidOutVnd'] as int,
      availableVnd: online['availableVnd'] as int,
    );
  }
}
