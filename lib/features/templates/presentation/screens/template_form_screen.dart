import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/media/photo_picker.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/responsive.dart';
import '../../../catalog/presentation/widgets/bag_image.dart';
import '../../domain/entities/bag_template.dart';
import '../bloc/template_form_bloc.dart';
import '../template_labels.dart';

/// Add or edit a bag template (owners): name, prices, notes, then its photo, and whether it is still sold.
class TemplateFormScreen extends StatefulWidget {
  const TemplateFormScreen({super.key});

  @override
  State<TemplateFormScreen> createState() => _TemplateFormScreenState();
}

class _TemplateFormScreenState extends State<TemplateFormScreen> {
  final _form = GlobalKey<FormState>();
  late final BagTemplate? _initial = context.read<TemplateFormBloc>().state.template;
  late final _name = TextEditingController(text: _initial?.name);
  late final _description = TextEditingController(text: _initial?.description);
  late final _allergens = TextEditingController(text: _initial?.allergens);
  late final _original = TextEditingController(text: _initial?.originalPrice.toString());
  late final _sale = TextEditingController(text: _initial?.salePrice.toString());

  @override
  void dispose() {
    for (final c in [_name, _description, _allergens, _original, _sale]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    context.read<TemplateFormBloc>().add(
      TemplateSaved(
        TemplateInput(
          name: _name.text.trim(),
          description: _description.text.trim().isEmpty ? null : _description.text.trim(),
          allergens: _allergens.text.trim().isEmpty ? null : _allergens.text.trim(),
          originalPrice: parseVnd(_original.text)!,
          salePrice: parseVnd(_sale.text)!,
        ),
      ),
    );
  }

  /// Typed text that differs from what is saved (or, on a new form, any text at all).
  bool get _dirty {
    final t = context.read<TemplateFormBloc>().state.template;
    return _name.text.trim() != (t?.name ?? '') ||
        _description.text.trim() != (t?.description ?? '') ||
        _allergens.text.trim() != (t?.allergens ?? '') ||
        _original.text != (t?.originalPrice.toString() ?? '') ||
        _sale.text != (t?.salePrice.toString() ?? '');
  }

  Future<void> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Bỏ thay đổi chưa lưu?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Ở lại')),
          FilledButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('Bỏ')),
        ],
      ),
    );
    if (leave == true && mounted) context.pop();
  }

  Future<void> _pickPhoto() async {
    final source = await showModalBottomSheet<PhotoSource>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Chụp ảnh'),
              onTap: () => Navigator.pop(sheet, PhotoSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Chọn từ thư viện'),
              onTap: () => Navigator.pop(sheet, PhotoSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    final photo = await sl<PhotoPicker>().pick(source);
    if (photo != null && mounted) context.read<TemplateFormBloc>().add(TemplatePhotoChosen(photo));
  }

  Future<void> _toggleArchive(BagTemplate t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(t.archived ? 'Bán lại túi này?' : 'Ngừng bán túi này?'),
        content: Text(
          t.archived
              ? 'Túi sẽ xuất hiện lại khi bạn lên lịch bán.'
              : 'Túi không còn được lên lịch bán. Vé khách đã đặt vẫn giữ nguyên.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Không')),
          FilledButton(onPressed: () => Navigator.pop(dialog, true), child: Text(t.archived ? 'Bán lại' : 'Ngừng bán')),
        ],
      ),
    );
    if (ok == true && mounted) context.read<TemplateFormBloc>().add(const TemplateArchiveToggled());
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<TemplateFormBloc, TemplateFormState>(
    listenWhen: (prev, next) => prev.status != next.status && next.status != Status.loading,
    listener: (context, state) {
      final message = state.failure != null
          ? templateError(state.failure!)
          : switch (state.action) {
              TemplateAction.save => 'Đã lưu túi mẫu.',
              TemplateAction.photo => 'Đã cập nhật ảnh.',
              TemplateAction.archive => state.template!.archived ? 'Đã ngừng bán túi này.' : 'Đã bán lại túi này.',
              null => null,
            };
      if (message != null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      }
    },
    builder: (context, state) {
      final t = state.template;
      final text = Theme.of(context).textTheme;
      final busy = state.busy;
      return PopScope(
        canPop: !_dirty,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _confirmLeave();
        },
        child: Scaffold(
        appBar: AppBar(title: Text(t == null ? 'Thêm túi mẫu' : 'Sửa túi mẫu')),
        body: Form(
          key: _form,
          onChanged: () => setState(() {}),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 32.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _name,
                  enabled: !busy,
                  decoration: const InputDecoration(labelText: 'Tên túi', hintText: 'Túi bánh mì cuối ngày'),
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.sentences,
                  validator: templateNameError,
                ),
                SizedBox(height: 16.h),
                TextFormField(
                  controller: _original,
                  enabled: !busy,
                  decoration: const InputDecoration(labelText: 'Giá gốc (đ)', hintText: '70000'),
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: priceError,
                ),
                SizedBox(height: 16.h),
                TextFormField(
                  controller: _sale,
                  enabled: !busy,
                  decoration: const InputDecoration(labelText: 'Giá bán (đ)', hintText: '29000'),
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (v) {
                    final e = priceError(v);
                    if (e != null) return e;
                    final original = parseVnd(_original.text);
                    return original != null && parseVnd(v)! > original ? 'Giá bán không được cao hơn giá gốc.' : null;
                  },
                ),
                SizedBox(height: 16.h),
                TextFormField(
                  controller: _description,
                  enabled: !busy,
                  decoration: const InputDecoration(labelText: 'Trong túi thường có (không bắt buộc)'),
                  maxLines: 3,
                  textInputAction: TextInputAction.next,
                  maxLength: 500,
                ),
                SizedBox(height: 8.h),
                TextFormField(
                  controller: _allergens,
                  enabled: !busy,
                  decoration: const InputDecoration(
                    labelText: 'Có thể chứa chất gây dị ứng (không bắt buộc)',
                    hintText: 'trứng, sữa, đậu phộng',
                  ),
                  maxLength: 200,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) {
                    if (!busy) _save();
                  },
                ),
                SizedBox(height: 8.h),
                FilledButton(
                  onPressed: busy ? null : _save,
                  style: FilledButton.styleFrom(minimumSize: Size.fromHeight(buttonHeight())),
                  child: busy && state.action == TemplateAction.save
                      ? SizedBox.square(dimension: 22.r, child: const CircularProgressIndicator(strokeWidth: 2.5))
                      : Text(t == null ? 'Lưu túi mẫu' : 'Lưu thay đổi'),
                ),
                SizedBox(height: 28.h),
                Text('Ảnh túi', style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                SizedBox(height: 8.h),
                if (t == null)
                  Text('Lưu túi trước, rồi thêm ảnh.', style: text.bodyMedium?.copyWith(color: AppColors.muted))
                else ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16.r),
                    child: AspectRatio(
                      aspectRatio: 4 / 3,
                      child: BagImage(url: t.imageMd),
                    ),
                  ),
                  SizedBox(height: 8.h),
                  OutlinedButton.icon(
                    onPressed: busy ? null : _pickPhoto,
                    icon: busy && state.action == TemplateAction.photo
                        ? SizedBox.square(dimension: 18.r, child: const CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.add_a_photo_outlined),
                    label: Text(t.hasPhoto ? 'Đổi ảnh' : 'Thêm ảnh'),
                    style: OutlinedButton.styleFrom(minimumSize: Size.fromHeight(buttonHeight(48))),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    'JPG hoặc PNG, tối đa 5 MB. Ảnh sẽ được cắt khung 4:3.',
                    style: text.bodySmall?.copyWith(color: AppColors.muted),
                  ),
                  SizedBox(height: 28.h),
                  TextButton(
                    onPressed: busy ? null : () => _toggleArchive(t),
                    style: TextButton.styleFrom(
                      foregroundColor: t.archived ? AppColors.primaryStrong : Theme.of(context).colorScheme.error,
                      minimumSize: Size.fromHeight(buttonHeight(48)),
                    ),
                    child: Text(t.archived ? 'Bán lại túi này' : 'Ngừng bán túi này'),
                  ),
                ],
              ],
            ),
          ),
        ),
        bottomNavigationBar: t == null
            ? null
            : SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 12.h),
                  child: FilledButton.tonal(
                    onPressed: () => Navigator.maybePop(context),
                    style: FilledButton.styleFrom(minimumSize: Size.fromHeight(buttonHeight())),
                    child: Text(
                      'Xong · ${t.name} ${formatVnd(t.salePrice)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
      ));
    },
  );
}
