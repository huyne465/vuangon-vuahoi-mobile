import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/media/photo_picker.dart';
import '../entities/bag_template.dart';

abstract class TemplateRepository {
  Future<Either<Failure, List<BagTemplate>>> list(String storeId);
  Future<Either<Failure, BagTemplate>> create(String storeId, TemplateInput input);
  Future<Either<Failure, BagTemplate>> update(String storeId, String templateId, TemplateInput input);
  Future<Either<Failure, BagTemplate>> setArchived(String storeId, String templateId, bool archived);
  Future<Either<Failure, BagTemplate>> uploadPhoto(String storeId, String templateId, PickedPhoto photo);
}
