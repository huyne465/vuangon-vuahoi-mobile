import 'package:flutter/material.dart';

import '../../domain/entities/bag_query.dart';
import '../catalog_labels.dart';

/// Opens the filter sheet. Returns the picked (category, sort), or null if dismissed.
Future<(String?, BagSort)?> showFilterSheet(BuildContext context, BagQuery current) =>
    showModalBottomSheet<(String?, BagSort)>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true, // size to content instead of the default 9/16 of the screen
      builder: (_) => _FilterSheet(category: current.category, sort: current.sort),
    );

/// The picks stay local until "Xem kết quả", so dismissing the sheet changes nothing.
class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.category, required this.sort});
  final String? category;
  final BagSort sort;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late String? _category = widget.category;
  late BagSort _sort = widget.sort;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget heading(String label) => Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 8),
          child: Text(label, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
        );
    return SafeArea(
      // Scrolls when large text or a short screen makes the chips taller than the sheet.
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Bộ lọc', style: text.titleLarge),
          heading('Loại túi'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            ChoiceChip(
              label: const Text('Tất cả'),
              selected: _category == null,
              onSelected: (_) => setState(() => _category = null),
            ),
            for (final MapEntry(key: value, value: label) in categoryLabels.entries)
              ChoiceChip(
                label: Text(label),
                selected: _category == value,
                onSelected: (_) => setState(() => _category = value),
              ),
          ]),
          heading('Sắp xếp'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final sort in BagSort.values)
              ChoiceChip(
                label: Text(sort.label),
                selected: _sort == sort,
                onSelected: (_) => setState(() => _sort = sort),
              ),
          ]),
          const SizedBox(height: 24),
          Row(children: [
            TextButton(
              onPressed: () => setState(() {
                _category = null;
                _sort = BagSort.soonest;
              }),
              child: const Text('Đặt lại'),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton(
                onPressed: () => Navigator.pop(context, (_category, _sort)),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                child: const Text('Xem kết quả'),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
