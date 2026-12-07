import 'package:dartz/dartz.dart';

import '../../../../core/abstracts/base_usecase.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/media/photo_picker.dart';
import '../entities/bag_template.dart';
import '../repositories/template_repository.dart';

class GetTemplatesUsecase implements UseCase<List<BagTemplate>, String> {
  GetTemplatesUsecase(this.repository);
  final TemplateRepository repository;

  @override
  Future<Either<Failure, List<BagTemplate>>> call(String storeId) => repository.list(storeId);
}

/// Creates a template, or updates it when [templateId] is set.
class SaveTemplateUsecase implements UseCase<BagTemplate, ({String storeId, String? templateId, TemplateInput input})> {
  SaveTemplateUsecase(this.repository);
  final TemplateRepository repository;

  @override
  Future<Either<Failure, BagTemplate>> call(({String storeId, String? templateId, TemplateInput input}) p) =>
      p.templateId == null
      ? repository.create(p.storeId, p.input)
      : repository.update(p.storeId, p.templateId!, p.input);
}

class SetTemplateArchivedUsecase implements UseCase<BagTemplate, ({String storeId, String templateId, bool archived})> {
  SetTemplateArchivedUsecase(this.repository);
  final TemplateRepository repository;

  @override
  Future<Either<Failure, BagTemplate>> call(({String storeId, String templateId, bool archived}) p) =>
      repository.setArchived(p.storeId, p.templateId, p.archived);
}

class UploadTemplatePhotoUsecase
    implements UseCase<BagTemplate, ({String storeId, String templateId, PickedPhoto photo})> {
  UploadTemplatePhotoUsecase(this.repository);
  final TemplateRepository repository;

  @override
  Future<Either<Failure, BagTemplate>> call(({String storeId, String templateId, PickedPhoto photo}) p) =>
      repository.uploadPhoto(p.storeId, p.templateId, p.photo);
}
