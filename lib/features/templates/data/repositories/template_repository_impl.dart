import 'package:dartz/dartz.dart';

import '../../../../core/abstracts/base_repository.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/media/photo_picker.dart';
import '../../domain/entities/bag_template.dart';
import '../../domain/repositories/template_repository.dart';
import '../datasources/template_remote_datasource.dart';

class TemplateRepositoryImpl with BaseRepository implements TemplateRepository {
  TemplateRepositoryImpl({required this.remote});
  final TemplateRemoteDataSource remote;

  @override
  Future<Either<Failure, List<BagTemplate>>> list(String storeId) => guard(() => remote.list(storeId));

  @override
  Future<Either<Failure, BagTemplate>> create(String storeId, TemplateInput input) =>
      guard(() => remote.create(storeId, input));

  @override
  Future<Either<Failure, BagTemplate>> update(String storeId, String templateId, TemplateInput input) =>
      guard(() => remote.update(storeId, templateId, input));

  @override
  Future<Either<Failure, BagTemplate>> setArchived(String storeId, String templateId, bool archived) =>
      guard(() => remote.setArchived(storeId, templateId, archived));

  @override
  Future<Either<Failure, BagTemplate>> uploadPhoto(String storeId, String templateId, PickedPhoto photo) =>
      guard(() => remote.uploadPhoto(storeId, templateId, photo));
}
