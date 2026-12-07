import '../../../../core/abstracts/base_remote_datasource.dart';
import '../../domain/entities/me.dart';
import '../models/me_model.dart';

/// Our API's view of the signed-in user. The token comes from AuthInterceptor.
class MeRemoteDataSource extends BaseRemoteDataSource {
  MeRemoteDataSource(super.dio);

  Future<MeModel> getMe() => safeCall(() => dio.get('/me'), (data) => MeModel.fromJson(data as Map<String, dynamic>));

  /// 204 on success; 503 `SERVICE_UNAVAILABLE` when the server cannot delete right now.
  Future<void> deleteAccount() => safeCall(() => dio.delete<dynamic>('/me'), (_) {});

  Future<ProfileModel> saveProfile(Profile profile) => safeCall(
        () => dio.put('/me/profile', data: ProfileModel.toJson(profile)),
        (data) => ProfileModel.fromJson(data as Map<String, dynamic>),
      );
}
