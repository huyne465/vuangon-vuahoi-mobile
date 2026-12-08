import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/media/photo_picker.dart';
import '../../../../core/utils/responsive.dart';
import '../bloc/issue_bloc.dart';
import '../reservation_labels.dart';

/// "Báo lỗi túi": a photo and a few words about what was wrong with the bag. Pops with `true` once sent.
class IssueScreen extends StatefulWidget {
  const IssueScreen({super.key});

  @override
  State<IssueScreen> createState() => _IssueScreenState();
}

class _IssueScreenState extends State<IssueScreen> {
  static const maxLength = 1000;
  final _description = TextEditingController();
  PickedPhoto? _photo;
  bool _tried = false; // show "add a photo" only after the first Gửi

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final source = await showModalBottomSheet<PhotoSource>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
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
        ]),
      ),
    );
    if (source == null || !mounted) return;
    final photo = await sl<PhotoPicker>().pick(source);
    if (photo != null && mounted) setState(() => _photo = photo);
  }

  bool get _textOk => _description.text.trim().isNotEmpty;

  void _send() {
    setState(() => _tried = true);
    final photo = _photo;
    if (photo == null || !_textOk) return;
    context.read<IssueBloc>().add(IssueSubmitted(photo, _description.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return BlocConsumer<IssueBloc, IssueState>(
      listenWhen: (prev, next) => next.status == Status.success,
      listener: (context, state) => context.pop(true),
      builder: (context, state) {
        final sending = state.status == Status.loading;
        final photo = _photo;
        return Scaffold(
          appBar: AppBar(title: const Text('Báo lỗi túi')),
          body: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 32.h),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Chụp ảnh túi và cho quán biết túi gặp vấn đề gì.', style: text.bodyMedium?.copyWith(color: AppColors.muted)),
              SizedBox(height: 16.h),
              if (photo != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(16.r),
                  child: SizedBox(
                    height: 200.h,
                    child: Image.memory(
                      Uint8List.fromList(photo.bytes),
                      fit: BoxFit.cover,
                      semanticLabel: 'Ảnh túi bị lỗi',
                      errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.soft, child: Center(child: Icon(Icons.image_outlined))),
                    ),
                  ),
                ),
              if (photo != null) SizedBox(height: 8.h),
              OutlinedButton.icon(
                onPressed: sending ? null : _pickPhoto,
                style: OutlinedButton.styleFrom(minimumSize: Size.fromHeight(buttonHeight())),
                icon: const Icon(Icons.photo_camera_outlined),
                label: Text(photo == null ? 'Thêm ảnh' : 'Đổi ảnh'),
              ),
              if (_tried && photo == null)
                Padding(
                  padding: EdgeInsets.only(top: 6.h),
                  child: Text('Thêm ảnh túi để gửi.', style: text.bodySmall?.copyWith(color: scheme.error)),
                ),
              SizedBox(height: 16.h),
              TextField(
                controller: _description,
                enabled: !sending,
                minLines: 3,
                maxLines: 6,
                maxLength: maxLength,
                inputFormatters: [LengthLimitingTextInputFormatter(maxLength)],
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Mô tả lỗi',
                  alignLabelWithHint: true,
                  errorText: _tried && !_textOk ? 'Nhập mô tả lỗi.' : null,
                ),
              ),
              if (state.failure case final failure?)
                Padding(
                  padding: EdgeInsets.only(top: 8.h),
                  child: Text(issueError(failure), style: text.bodyMedium?.copyWith(color: scheme.error)),
                ),
              SizedBox(height: 16.h),
              FilledButton(
                onPressed: sending ? null : _send,
                style: FilledButton.styleFrom(minimumSize: Size.fromHeight(buttonHeight())),
                child: sending
                    ? SizedBox.square(dimension: 20.r, child: const CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Gửi'),
              ),
            ]),
          ),
        );
      },
    );
  }
}
