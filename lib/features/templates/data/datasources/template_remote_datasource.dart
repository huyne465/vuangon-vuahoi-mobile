import 'package:dio/dio.dart';

import '../../../../core/abstracts/base_remote_datasource.dart';
import '../../../../core/media/photo_picker.dart';
import '../../domain/entities/bag_template.dart';
import '../models/bag_template_model.dart';

class TemplateRemoteDataSource extends BaseRemoteDataSource {
  TemplateRemoteDataSource(super.dio);

  BagTemplateModel _one(dynamic data) => BagTemplateModel.fromJson(data as Map<String, dynamic>);

  Future<List<BagTemplateModel>> list(String storeId) => safeCall(
    () => dio.get('/store/$storeId/templates'),
    (data) => [for (final t in (data as Map<String, dynamic>)['items'] as List) _one(t)],
  );

  Future<BagTemplateModel> create(String storeId, TemplateInput input) =>
      safeCall(() => dio.post('/store/$storeId/templates', data: input.toJson()), _one);

  Future<BagTemplateModel> update(String storeId, String id, TemplateInput input) =>
      safeCall(() => dio.patch('/store/$storeId/templates/$id', data: input.toJson()), _one);

  Future<BagTemplateModel> setArchived(String storeId, String id, bool archived) =>
      safeCall(() => dio.post('/store/$storeId/templates/$id/${archived ? 'archive' : 'unarchive'}'), _one);

  Future<BagTemplateModel> uploadPhoto(String storeId, String id, PickedPhoto photo) => safeCall(
    () => dio.put(
      '/store/$storeId/templates/$id/photo',
      data: FormData.fromMap({'photo': MultipartFile.fromBytes(photo.bytes, filename: photo.name)}),
    ),
    _one,
  );
}
