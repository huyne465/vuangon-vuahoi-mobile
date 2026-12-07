import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/media/photo_picker.dart';
import '../../domain/entities/bag_template.dart';
import '../../domain/usecases/template_usecases.dart';

sealed class TemplateFormEvent extends Equatable {
  const TemplateFormEvent();

  @override
  List<Object?> get props => [];
}

class TemplateSaved extends TemplateFormEvent {
  const TemplateSaved(this.input);
  final TemplateInput input;

  @override
  List<Object?> get props => [input];
}

class TemplatePhotoChosen extends TemplateFormEvent {
  const TemplatePhotoChosen(this.photo);
  final PickedPhoto photo;
}

class TemplateArchiveToggled extends TemplateFormEvent {
  const TemplateArchiveToggled();
}

/// What the last action was, so the screen says the right thing.
enum TemplateAction { save, photo, archive }

class TemplateFormState extends Equatable {
  const TemplateFormState({this.template, this.status = Status.initial, this.action, this.failure});

  /// The template as saved on the server; null until a new one is first saved.
  final BagTemplate? template;
  final Status status;
  final TemplateAction? action;
  final Failure? failure;

  bool get busy => status == Status.loading;

  @override
  List<Object?> get props => [template, status, action, failure];

  @override
  String toString() => '${action?.name ?? 'idle'}:${status.name}${failure == null ? '' : '($failure)'}';
}

/// Creates or edits one bag template, then its photo and whether it is sold.
class TemplateFormBloc extends Bloc<TemplateFormEvent, TemplateFormState> {
  TemplateFormBloc({
    required this.save,
    required this.uploadPhoto,
    required this.setArchived,
    required this.storeId,
    BagTemplate? initial,
  }) : super(TemplateFormState(template: initial)) {
    on<TemplateFormEvent>(_onEvent, transformer: droppable()); // one action at a time
  }

  final SaveTemplateUsecase save;
  final UploadTemplatePhotoUsecase uploadPhoto;
  final SetTemplateArchivedUsecase setArchived;
  final String storeId;

  Future<void> _onEvent(TemplateFormEvent event, Emitter<TemplateFormState> emit) async {
    final current = state.template;
    final action = switch (event) {
      TemplateSaved() => TemplateAction.save,
      TemplatePhotoChosen() => TemplateAction.photo,
      TemplateArchiveToggled() => TemplateAction.archive,
    };
    if (action != TemplateAction.save && current == null) return; // nothing to attach a photo to yet
    emit(TemplateFormState(template: current, status: Status.loading, action: action));
    final result = await switch (event) {
      TemplateSaved(:final input) => save((storeId: storeId, templateId: current?.id, input: input)),
      TemplatePhotoChosen(:final photo) => uploadPhoto((storeId: storeId, templateId: current!.id, photo: photo)),
      TemplateArchiveToggled() => setArchived((storeId: storeId, templateId: current!.id, archived: !current.archived)),
    };
    emit(
      result.fold(
        (failure) => TemplateFormState(template: current, status: Status.failure, action: action, failure: failure),
        (saved) => TemplateFormState(template: saved, status: Status.success, action: action),
      ),
    );
  }
}
