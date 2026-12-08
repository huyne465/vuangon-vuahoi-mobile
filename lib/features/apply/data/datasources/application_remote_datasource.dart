import 'package:dio/dio.dart';

import '../../../../core/abstracts/base_remote_datasource.dart';
import '../../domain/entities/store_application.dart';
import '../models/store_application_model.dart';

/// Store applications on our API. The token comes from AuthInterceptor.
class ApplicationRemoteDataSource extends BaseRemoteDataSource {
  ApplicationRemoteDataSource(super.dio);

  /// 201 with the new application; photos go up as repeated `photos` parts.
  Future<StoreApplicationModel> submit(ApplicationForm form) => safeCall(
    () => dio.post(
      '/me/store-applications',
      data: FormData.fromMap({
        'name': form.name,
        'category': form.category,
        'address': form.address,
        if (form.district.isNotEmpty) 'district': form.district,
        'phone': form.phone,
        if (form.description.isNotEmpty) 'description': form.description,
        'taxCode': form.taxCode,
        'photos': [
          for (final p in form.photos)
            MultipartFile.fromBytes(p.bytes, filename: p.name),
        ],
      }),
    ),
    (data) => StoreApplicationModel.fromJson(data as Map<String, dynamic>),
  );

  Future<StoreApplicationModel?> getLatest() => safeCall(
    () => dio.get('/me/store-applications/latest'),
    (data) => switch ((data as Map<String, dynamic>)['application']) {
      final Map<String, dynamic> a => StoreApplicationModel.fromJson(a),
      _ => null,
    },
  );
}
