import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/constants/config/env.dart';
import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/location/device_location.dart';
import '../../../../core/media/choose_photo.dart';
import '../../../../core/media/photo_picker.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/form_error.dart';
import '../../../../core/widgets/note_box.dart';
import '../../../../core/widgets/tag.dart';
import '../../../catalog/presentation/catalog_labels.dart';
import '../../data/application_draft.dart';
import '../../domain/entities/store_application.dart';
import '../application_labels.dart';
import '../bloc/apply_bloc.dart';

/// "Đăng ký bán hàng": two steps (shop details, then legal papers and photos). Pops with `true` once sent.
/// [initial]: a rejected application whose text is pre-filled (photos have to be added again).
class ApplyScreen extends StatefulWidget {
  const ApplyScreen({super.key, this.initial});
  final StoreApplication? initial;

  @override
  State<ApplyScreen> createState() => _ApplyScreenState();
}

class _ApplyScreenState extends State<ApplyScreen> {
  static const maxPhotos = 3;
  final _step1 = GlobalKey<FormState>();
  final _step2 = GlobalKey<FormState>();
  final _scroll = ScrollController();
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _district = TextEditingController();
  final _phone = TextEditingController();
  final _description = TextEditingController();
  final _taxCode = TextEditingController();
  final _photos = <PickedPhoto>[];
  String? _category;
  bool _agreed = false;
  bool _tried =
      false; // show "add a photo" and "tick the box" only after the first Gửi
  int _step = 0;

  @override
  void initState() {
    super.initState();
    final a = widget.initial;
    if (a != null) {
      _fill({
        'name': a.name,
        'category': a.category,
        'address': a.address,
        'district': a.district ?? '',
        'phone': a.phone,
        'description': a.description ?? '',
        'taxCode': a.taxCode,
      });
    } else {
      sl<ApplicationDraft>().load().then((draft) {
        if (mounted) setState(() => _fill(draft));
      });
    }
  }

  /// Fills only what the user has not typed yet.
  void _fill(Map<String, String> v) {
    void put(TextEditingController c, String key) {
      if (c.text.isEmpty) c.text = v[key] ?? '';
    }

    put(_name, 'name');
    put(_address, 'address');
    put(_district, 'district');
    put(_phone, 'phone');
    put(_description, 'description');
    put(_taxCode, 'taxCode');
    final category = v['category'];
    if (_category == null && categoryLabels.containsKey(category)) {
      _category = category;
    }
  }

  void _saveDraft() => sl<ApplicationDraft>().save({
    'name': _name.text,
    'category': _category ?? '',
    'address': _address.text,
    'district': _district.text,
    'phone': _phone.text,
    'description': _description.text,
    'taxCode': _taxCode.text,
  });

  @override
  void dispose() {
    for (final c in [
      _scroll,
      _name,
      _address,
      _district,
      _phone,
      _description,
      _taxCode,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _goTo(int step) {
    setState(() => _step = step);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _back() => _step == 0 ? context.pop() : _goTo(0);

  void _next() {
    if (_step1.currentState!.validate()) _goTo(1);
  }

  Future<void> _addPhoto() async {
    final photo = await choosePhoto(context);
    if (photo != null && mounted) setState(() => _photos.add(photo));
  }

  void _send() {
    setState(() => _tried = true);
    final ok = _step2.currentState!.validate();
    if (!ok || _photos.isEmpty || !_agreed) return;
    context.read<ApplyBloc>().add(
      ApplySubmitted(
        ApplicationForm(
          name: _name.text.trim(),
          category: _category!,
          address: _address.text.trim(),
          district: _district.text.trim(),
          phone: phoneDigits(_phone.text),
          description: _description.text.trim(),
          taxCode: _taxCode.text.trim(),
          photos: List.of(_photos),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return BlocConsumer<ApplyBloc, ApplyState>(
      listenWhen: (prev, next) => next.status == Status.success,
      listener: (context, state) async {
        await sl<ApplicationDraft>().clear();
        if (context.mounted) context.pop(true);
      },
      builder: (context, state) {
        final sending = state.status == Status.loading;
        return PopScope(
          canPop: _step == 0,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _goTo(0);
          },
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Đăng ký bán hàng'),
              leading: BackButton(onPressed: _back),
            ),
            body: ListView(
              controller: _scroll,
              padding: EdgeInsets.fromLTRB(
                16.w,
                8.h,
                16.w,
                32.h + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                Semantics(
                  label: 'Tiến độ đăng ký',
                  value: 'Bước ${_step + 1} trên 2',
                  child: ExcludeSemantics(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4.r),
                      child: LinearProgressIndicator(
                        value: (_step + 1) / 2,
                        minHeight: 6.h,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 12.h),
                Eyebrow('BƯỚC ${_step + 1}/2'),
                SizedBox(height: 4.h),
                Text(
                  _step == 0 ? 'Thông tin quán' : 'Pháp lý & ảnh',
                  style: text.headlineSmall,
                ),
                SizedBox(height: 16.h),
                if (_step == 0) _stepOne() else _stepTwo(sending, state),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _stepOne() => Form(
    key: _step1,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Field(
          controller: _name,
          label: 'Tên quán',
          maxLength: 100,
          capitalization: TextCapitalization.words,
          validator: (v) => requiredLength(v, 'tên quán', min: 2, max: 100),
          onChanged: _saveDraft,
        ),
        DropdownButtonFormField<String>(
          key: ValueKey(_category),
          initialValue: _category,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Loại quán'),
          items: [
            for (final e in categoryLabels.entries)
              DropdownMenuItem(value: e.key, child: Text(e.value)),
          ],
          validator: (v) => v == null ? 'Chọn loại quán.' : null,
          onChanged: (v) {
            setState(() => _category = v);
            _saveDraft();
          },
        ),
        SizedBox(height: 16.h),
        _Field(
          controller: _address,
          label: 'Địa chỉ',
          maxLength: 200,
          maxLines: 2,
          validator: (v) => requiredLength(v, 'địa chỉ', min: 5, max: 200),
          onChanged: _saveDraft,
        ),
        _Field(
          controller: _district,
          label: 'Quận / huyện (không bắt buộc)',
          maxLength: 60,
          validator: (v) =>
              (v ?? '').trim().length > 60 ? 'Tối đa 60 ký tự.' : null,
          onChanged: _saveDraft,
        ),
        _Field(
          controller: _phone,
          label: 'Số điện thoại',
          hint: '0912 345 678',
          keyboardType: TextInputType.phone,
          validator: storePhoneError,
          onChanged: _saveDraft,
        ),
        _Field(
          controller: _description,
          label: 'Mô tả quán (không bắt buộc)',
          maxLength: 1000,
          showCounter: true,
          minLines: 3,
          maxLines: 6,
          action: TextInputAction.newline,
          validator: (v) =>
              (v ?? '').trim().length > 1000 ? 'Tối đa 1000 ký tự.' : null,
          onChanged: _saveDraft,
        ),
        SizedBox(height: 8.h),
        FilledButton(
          onPressed: _next,
          style: FilledButton.styleFrom(
            minimumSize: Size.fromHeight(buttonHeight()),
          ),
          child: const Text('Tiếp tục'),
        ),
      ],
    ),
  );

  Widget _stepTwo(bool sending, ApplyState state) {
    final text = Theme.of(context).textTheme;
    final error = Theme.of(context).colorScheme.error;
    return Form(
      key: _step2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.initial != null) ...[
            const NoteBox(
              'Thông tin quán đã điền sẵn. Thêm lại ảnh món để gửi.',
            ),
            SizedBox(height: 16.h),
          ],
          _Field(
            controller: _taxCode,
            label: 'Số GPKD hoặc mã số thuế',
            maxLength: 30,
            enabled: !sending,
            capitalization: TextCapitalization.characters,
            action: TextInputAction.done,
            validator: (v) =>
                requiredLength(v, 'số GPKD hoặc mã số thuế', min: 5, max: 30),
            onChanged: _saveDraft,
          ),
          Text('Ảnh món (1–3 ảnh)', style: text.titleSmall),
          SizedBox(height: 8.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: [
              for (final (i, photo) in _photos.indexed)
                _Thumb(
                  photo: photo,
                  index: i + 1,
                  onRemove: sending
                      ? null
                      : () => setState(() => _photos.removeAt(i)),
                ),
            ],
          ),
          if (_photos.length < maxPhotos) ...[
            SizedBox(height: 8.h),
            OutlinedButton.icon(
              onPressed: sending ? null : _addPhoto,
              style: OutlinedButton.styleFrom(
                minimumSize: Size.fromHeight(buttonHeight(48)),
              ),
              icon: const Icon(Icons.add_a_photo_outlined),
              label: Text(_photos.isEmpty ? 'Thêm ảnh món' : 'Thêm ảnh khác'),
            ),
          ],
          if (_tried && _photos.isEmpty)
            Padding(
              padding: EdgeInsets.only(top: 6.h),
              child: Text(
                'Thêm ít nhất 1 ảnh món.',
                style: text.bodySmall?.copyWith(color: error),
              ),
            ),
          SizedBox(height: 16.h),
          CheckboxListTile(
            value: _agreed,
            onChanged: sending
                ? null
                : (v) => setState(() => _agreed = v ?? false),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text('Tôi đồng ý Điều khoản đối tác'),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () =>
                  sl<ExternalLauncher>().open(Uri.parse(partnerTermsUrl)),
              style: TextButton.styleFrom(
                minimumSize: Size(48.w, buttonHeight(48)),
              ),
              icon: Icon(Icons.open_in_new, size: 18.r),
              label: const Text('Đọc Điều khoản đối tác'),
            ),
          ),
          if (_tried && !_agreed)
            Text(
              'Đồng ý Điều khoản đối tác để gửi hồ sơ.',
              style: text.bodySmall?.copyWith(color: error),
            ),
          SizedBox(height: 16.h),
          SubmitButton(label: 'Gửi hồ sơ', busy: sending, onPressed: _send),
          if (state.failure case final failure?) FormError(applyError(failure)),
        ],
      ),
    );
  }
}

/// A text field that shows its error when focus leaves it (and live after that).
class _Field extends StatefulWidget {
  const _Field({
    required this.controller,
    required this.label,
    required this.validator,
    required this.onChanged,
    this.hint,
    this.maxLength,
    this.showCounter = false,
    this.minLines,
    this.maxLines = 1,
    this.enabled = true,
    this.keyboardType,
    this.capitalization = TextCapitalization.sentences,
    this.action = TextInputAction.next,
  });
  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? Function(String?) validator;
  final VoidCallback onChanged;
  final int? maxLength;
  final bool showCounter;
  final int? minLines;
  final int maxLines;
  final bool enabled;
  final TextInputType? keyboardType;
  final TextCapitalization capitalization;
  final TextInputAction action;

  @override
  State<_Field> createState() => _FieldState();
}

class _FieldState extends State<_Field> {
  final _key = GlobalKey<FormFieldState<String>>();
  final _focus = FocusNode();
  bool _blurred = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (_focus.hasFocus || !mounted) return;
      setState(() => _blurred = true);
      _key.currentState?.validate();
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: 16.h),
    child: TextFormField(
      key: _key,
      controller: widget.controller,
      focusNode: _focus,
      enabled: widget.enabled,
      minLines: widget.minLines,
      maxLines: widget.maxLines,
      keyboardType: widget.keyboardType,
      textCapitalization: widget.capitalization,
      textInputAction: widget.action,
      maxLength: widget.maxLength,
      inputFormatters: [
        if (widget.maxLength case final n?) LengthLimitingTextInputFormatter(n),
      ],
      autovalidateMode: _blurred
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
      validator: widget.validator,
      onChanged: (_) => widget.onChanged(),
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint,
        alignLabelWithHint: widget.minLines != null,
        counterText: widget.showCounter ? null : '',
      ),
    ),
  );
}

/// A chosen photo with a 48dp remove button.
class _Thumb extends StatelessWidget {
  const _Thumb({
    required this.photo,
    required this.index,
    required this.onRemove,
  });
  final PickedPhoto photo;
  final int index;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final size = 88.r;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12.r),
              child: Image.memory(
                Uint8List.fromList(photo.bytes),
                fit: BoxFit.cover,
                semanticLabel: 'Ảnh món $index',
                errorBuilder: (_, _, _) => const ColoredBox(
                  color: AppColors.soft,
                  child: Center(child: Icon(Icons.image_outlined)),
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: IconButton(
              tooltip: 'Xóa ảnh món $index',
              onPressed: onRemove,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.ink.withValues(alpha: 0.7),
                foregroundColor: Colors.white,
                minimumSize: const Size(48, 48),
              ),
              icon: Icon(Icons.close, size: 18.r),
            ),
          ),
        ],
      ),
    );
  }
}
