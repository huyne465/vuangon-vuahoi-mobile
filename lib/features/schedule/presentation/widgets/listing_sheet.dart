import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/responsive.dart';
import '../../../templates/domain/entities/bag_template.dart';
import '../../domain/entities/listing.dart';
import '../schedule_labels.dart';

/// Add a bag to the day, or change one already on it. Pops with the draft, or null.
Future<ListingDraft?> showListingSheet(
  BuildContext context, {
  required List<BagTemplate> templates,
  Listing? existing,
  required bool today,
}) => showModalBottomSheet<ListingDraft>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (_) => _ListingSheet(templates: templates, existing: existing, today: today),
);

class _ListingSheet extends StatefulWidget {
  const _ListingSheet({required this.templates, required this.existing, required this.today});
  final List<BagTemplate> templates;
  final Listing? existing;
  final bool today;

  @override
  State<_ListingSheet> createState() => _ListingSheetState();
}

TimeOfDay _vnTime(DateTime t) {
  final vn = t.toUtc().add(const Duration(hours: 7));
  return TimeOfDay(hour: vn.hour, minute: vn.minute);
}

String _hm(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
int _minutes(TimeOfDay t) => t.hour * 60 + t.minute;

class _ListingSheetState extends State<_ListingSheet> {
  final _form = GlobalKey<FormState>();
  late String? _templateId =
      widget.existing?.templateId ?? (widget.templates.length == 1 ? widget.templates.single.id : null);
  late final _quantity = TextEditingController(text: '${widget.existing?.quantityTotal ?? 5}');
  late TimeOfDay _start = widget.existing == null ? _defaultStart() : _vnTime(widget.existing!.pickupStart);
  late TimeOfDay _end = widget.existing == null ? _later(_start, 120) : _vnTime(widget.existing!.pickupEnd);
  String? _timeError;

  /// 18:00, or for today once that is too close, the next half hour at least 30 minutes away.
  TimeOfDay _defaultStart() {
    if (!widget.today) return const TimeOfDay(hour: 18, minute: 0);
    final vn = DateTime.now().toUtc().add(const Duration(hours: 7));
    final soonest = ((vn.hour * 60 + vn.minute + 30 + 29) ~/ 30) * 30;
    return _at(soonest < 18 * 60 ? 18 * 60 : soonest);
  }

  static TimeOfDay _at(int minutes) {
    final m = minutes.clamp(0, 23 * 60 + 59);
    return TimeOfDay(hour: m ~/ 60, minute: m % 60);
  }

  static TimeOfDay _later(TimeOfDay t, int minutes) => _at(_minutes(t) + minutes);

  /// Customers' tickets carry the pickup time, so it stays once anyone has booked.
  bool get _timesLocked => (widget.existing?.booked ?? 0) > 0;

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  Future<void> _pick(bool start) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: start ? _start : _end,
      builder: (context, child) =>
          MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (picked != null) setState(() => start ? _start = picked : _end = picked);
  }

  String? _checkTimes() {
    if (_minutes(_end) <= _minutes(_start)) return 'Giờ kết thúc phải sau giờ bắt đầu.';
    if (widget.today && !_timesLocked) {
      final vn = DateTime.now().toUtc().add(const Duration(hours: 7));
      if (_minutes(_start) <= vn.hour * 60 + vn.minute + 15) {
        return 'Giờ bắt đầu phải cách bây giờ hơn 15 phút để khách kịp đặt.';
      }
    }
    return null;
  }

  void _save() {
    final formOk = _form.currentState!.validate();
    setState(() => _timeError = _checkTimes());
    if (!formOk || _timeError != null) return;
    Navigator.pop(
      context,
      ListingDraft(
        templateId: _templateId!,
        quantity: int.parse(_quantity.text),
        pickupStart: _hm(_start),
        pickupEnd: _hm(_end),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                existing == null ? 'Thêm túi vào ngày' : 'Sửa ${existing.name}',
                style: text.titleLarge?.copyWith(fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 16.h),
              if (existing == null)
                DropdownButtonFormField<String>(
                  initialValue: _templateId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Túi'),
                  items: [
                    for (final t in widget.templates)
                      DropdownMenuItem(
                        value: t.id,
                        child: Text('${t.name} · ${formatVnd(t.salePrice)}', overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) => setState(() => _templateId = v),
                  validator: (v) => v == null ? 'Chọn túi.' : null,
                ),
              if (existing == null) SizedBox(height: 16.h),
              TextFormField(
                controller: _quantity,
                decoration: InputDecoration(
                  labelText: 'Số túi',
                  helperText: existing == null || existing.booked == 0 ? null : 'Khách đã đặt ${existing.booked} túi.',
                ),
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _save(),
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (v) {
                  final q = int.tryParse(v ?? '');
                  if (q == null || q < 1) return 'Nhập số túi, ít nhất 1.';
                  if (q > maxListingQuantity) return 'Tối đa $maxListingQuantity túi.';
                  if (existing != null && q < existing.booked) {
                    return 'Không ít hơn ${existing.booked} túi khách đã đặt.';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16.h),
              Text('Giờ khách đến lấy', style: text.titleSmall),
              SizedBox(height: 8.h),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _timesLocked ? null : () => _pick(true),
                      style: OutlinedButton.styleFrom(minimumSize: Size.fromHeight(buttonHeight(48))),
                      child: Text('Từ ${_hm(_start)}'),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _timesLocked ? null : () => _pick(false),
                      style: OutlinedButton.styleFrom(minimumSize: Size.fromHeight(buttonHeight(48))),
                      child: Text('Đến ${_hm(_end)}'),
                    ),
                  ),
                ],
              ),
              if (_timesLocked)
                Padding(
                  padding: EdgeInsets.only(top: 4.h),
                  child: Text(
                    'Đã có khách đặt nên không đổi giờ được.',
                    style: text.bodySmall?.copyWith(color: AppColors.muted),
                  ),
                ),
              if (_timeError case final error?)
                Padding(
                  padding: EdgeInsets.only(top: 4.h),
                  child: Text(error, style: text.bodySmall?.copyWith(color: Theme.of(context).colorScheme.error)),
                ),
              SizedBox(height: 20.h),
              FilledButton(
                onPressed: _save,
                style: FilledButton.styleFrom(minimumSize: Size.fromHeight(buttonHeight())),
                child: Text(existing == null ? 'Thêm vào lịch' : 'Lưu'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
