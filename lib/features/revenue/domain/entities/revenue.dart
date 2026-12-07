import 'package:equatable/equatable.dart';

/// A store's sales over a date range and its online balance. Amounts are whole VND.
class Revenue extends Equatable {
  const Revenue({
    required this.from,
    required this.to,
    required this.tickets,
    required this.bags,
    required this.grossVnd,
    required this.commissionBps,
    required this.sellerPayableVnd,
    required this.paidOutVnd,
    required this.availableVnd,
  });

  /// Vietnam dates, YYYY-MM-DD, inclusive.
  final String from;
  final String to;

  /// Tickets picked up in the range (any payment method) and what buyers paid for them.
  final int tickets;
  final int bags;
  final int grossVnd;

  /// The platform's commission, in basis points (1000 = 10%).
  final int commissionBps;

  /// Online payments: owed to the store so far, already paid out, and payable now (tickets at least 7 days old).
  final int sellerPayableVnd;
  final int paidOutVnd;
  final int availableVnd;

  /// Estimated commission on these sales, half up (the real figure comes with each settlement).
  int get commissionVnd => (grossVnd * commissionBps + 5000) ~/ 10000;

  bool get hasOnline => sellerPayableVnd != 0 || paidOutVnd != 0;

  @override
  List<Object?> get props => [from, to, tickets, bags, grossVnd, commissionBps, sellerPayableVnd, paidOutVnd, availableVnd];
}
