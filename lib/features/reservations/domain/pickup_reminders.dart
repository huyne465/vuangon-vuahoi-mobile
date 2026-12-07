import '../../../core/utils/formatters.dart';
import 'entities/reservation.dart';

/// How long before pickup starts the reminder fires.
const reminderLead = Duration(minutes: 30);

/// One local notification: what it says and when. [at] is a UTC instant.
class ReminderPlan {
  const ReminderPlan({required this.id, required this.reservationId, required this.at, required this.title, required this.body});
  final int id;
  final String reservationId;
  final DateTime at;
  final String title;
  final String body;
}

/// Local reminders for held tickets. No server push: the phone schedules them itself,
/// and [sync] rebuilds them from the ticket list, so they survive a reinstall or a new phone.
abstract class PickupReminders {
  /// Prepares the plugin. [onOpen] gets the ticket id when the user taps a reminder.
  Future<void> init(void Function(String reservationId) onOpen);

  /// Asks the OS for notification permission; a refusal changes nothing else.
  Future<void> requestPermission();

  /// Schedules the reminder for [reservation], if it needs one.
  Future<void> schedule(Reservation reservation);

  Future<void> cancel(String reservationId);

  /// Makes the scheduled reminders match [mine] exactly.
  Future<void> sync(List<Reservation> mine);

  Future<void> cancelAll();
}

/// A stable positive 31-bit id (FNV-1a) so the same ticket always maps to the same notification.
int reminderId(String reservationId) {
  var h = 0x811c9dc5;
  for (final unit in reservationId.codeUnits) {
    h = ((h ^ unit) * 0x01000193) & 0xffffffff;
  }
  return h & 0x7fffffff;
}

/// Held tickets whose pickup starts more than [reminderLead] from [now] get a reminder at
/// pickupStart - [reminderLead]; every other ticket gets none.
ReminderPlan? planReminder(Reservation r, DateTime now) {
  final at = r.pickupStart.toUtc().subtract(reminderLead);
  if (!r.isReserved || !at.isAfter(now.toUtc())) return null;
  return ReminderPlan(
    id: reminderId(r.id),
    reservationId: r.id,
    at: at,
    title: 'Sắp tới giờ nhận túi',
    body: '${r.bagName} ở ${r.store.name}, nhận từ ${vnHm(r.pickupStart)}. Mở vé để lấy mã QR.',
  );
}

List<ReminderPlan> planReminders(Iterable<Reservation> mine, DateTime now) =>
    [for (final r in mine) ?planReminder(r, now)];

/// Scheduled ids that no plan wants any more.
Set<int> staleReminderIds(Iterable<int> scheduled, Iterable<ReminderPlan> plans) =>
    scheduled.toSet().difference({for (final p in plans) p.id});
