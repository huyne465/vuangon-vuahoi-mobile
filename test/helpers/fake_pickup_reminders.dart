import 'package:vuangon_vuahoi/features/reservations/domain/entities/reservation.dart';
import 'package:vuangon_vuahoi/features/reservations/domain/pickup_reminders.dart';

/// Keeps what would be scheduled, keyed by reservation id, using the real planner.
class FakePickupReminders implements PickupReminders {
  final Map<String, ReminderPlan> scheduled = {};
  int permissionRequests = 0;
  void Function(String)? onOpen;

  @override
  Future<void> init(void Function(String reservationId) onOpen) async => this.onOpen = onOpen;

  @override
  Future<void> requestPermission() async => permissionRequests++;

  @override
  Future<void> schedule(Reservation reservation) async {
    final plan = planReminder(reservation, DateTime.now());
    plan == null ? scheduled.remove(reservation.id) : scheduled[reservation.id] = plan;
  }

  @override
  Future<void> cancel(String reservationId) async => scheduled.remove(reservationId);

  @override
  Future<void> sync(List<Reservation> mine) async {
    scheduled
      ..clear()
      ..addEntries([for (final p in planReminders(mine, DateTime.now())) MapEntry(p.reservationId, p)]);
  }

  @override
  Future<void> cancelAll() async => scheduled.clear();
}
