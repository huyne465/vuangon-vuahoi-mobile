import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/apply/data/application_draft.dart';
import '../../features/apply/data/datasources/application_remote_datasource.dart';
import '../../features/apply/data/repositories/application_repository_impl.dart';
import '../../features/apply/domain/repositories/application_repository.dart';
import '../../features/apply/domain/usecases/application_usecases.dart';
import '../../features/apply/presentation/bloc/application_bloc.dart';
import '../../features/apply/presentation/bloc/apply_bloc.dart';
import '../../features/auth/data/datasources/auth_remote_datasource.dart';
import '../../features/auth/data/datasources/me_remote_datasource.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/auth_usecases.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/bloc/delete_account_bloc.dart';
import '../../features/auth/presentation/bloc/profile_bloc.dart';
import '../../features/auth/presentation/bloc/sign_in_bloc.dart';
import '../../features/catalog/data/datasources/catalog_remote_datasource.dart';
import '../../features/catalog/data/repositories/catalog_repository_impl.dart';
import '../../features/catalog/domain/entities/bag.dart';
import '../../features/catalog/domain/repositories/catalog_repository.dart';
import '../../features/catalog/domain/usecases/get_bag_usecase.dart';
import '../../features/catalog/domain/usecases/get_bags_usecase.dart';
import '../../features/catalog/presentation/bloc/bag_detail_bloc.dart';
import '../../features/catalog/presentation/bloc/discover_bloc.dart';
import '../../features/reservations/data/datasources/reservation_remote_datasource.dart';
import '../../features/reservations/data/pickup_reminders_plugin.dart';
import '../../features/reservations/data/repositories/reservation_repository_impl.dart';
import '../../features/reservations/domain/pickup_reminders.dart';
import '../../features/reservations/domain/repositories/reservation_repository.dart';
import '../../features/reservations/domain/entities/reservation.dart';
import '../../features/reservations/domain/usecases/reservation_usecases.dart';
import '../../features/reservations/presentation/bloc/reserve_bloc.dart';
import '../../features/pickup/data/datasources/pickup_remote_datasource.dart';
import '../../features/pickup/data/repositories/pickup_repository_impl.dart';
import '../../features/pickup/domain/repositories/pickup_repository.dart';
import '../../features/pickup/domain/usecases/pickup_usecases.dart';
import '../../features/pickup/presentation/bloc/pickup_bloc.dart';
import '../../features/reservations/presentation/bloc/issue_bloc.dart';
import '../../features/reservations/presentation/bloc/ticket_bloc.dart';
import '../../features/reservations/presentation/bloc/tickets_bloc.dart';
import '../../features/orders/data/datasources/orders_remote_datasource.dart';
import '../../features/orders/data/repositories/orders_repository_impl.dart';
import '../../features/orders/domain/repositories/orders_repository.dart';
import '../../features/orders/domain/usecases/cancel_order_usecase.dart';
import '../../features/orders/domain/usecases/get_store_orders_usecase.dart';
import '../../features/orders/presentation/bloc/orders_bloc.dart';
import '../../features/store/data/datasources/store_remote_datasource.dart';
import '../../features/store/data/repositories/store_repository_impl.dart';
import '../../features/store/domain/repositories/store_repository.dart';
import '../../features/store/domain/usecases/get_store_usecase.dart';
import '../../features/store/presentation/bloc/store_bloc.dart';
import '../constants/config/env.dart';
import '../location/device_location.dart';
import '../config/app_config.dart';
import '../../features/revenue/data/datasources/revenue_remote_datasource.dart';
import '../../features/revenue/data/repositories/revenue_repository_impl.dart';
import '../../features/revenue/domain/repositories/revenue_repository.dart';
import '../../features/revenue/domain/usecases/get_revenue_usecase.dart';
import '../../features/revenue/presentation/bloc/revenue_bloc.dart';
import '../network/dio_client.dart';
import '../media/photo_picker.dart';
import '../../features/schedule/data/datasources/schedule_remote_datasource.dart';
import '../../features/schedule/data/repositories/schedule_repository_impl.dart';
import '../../features/schedule/domain/repositories/schedule_repository.dart';
import '../../features/schedule/domain/usecases/schedule_usecases.dart';
import '../../features/schedule/presentation/bloc/schedule_bloc.dart';
import '../../features/templates/data/datasources/template_remote_datasource.dart';
import '../../features/templates/data/repositories/template_repository_impl.dart';
import '../../features/templates/domain/entities/bag_template.dart';
import '../../features/templates/domain/repositories/template_repository.dart';
import '../../features/templates/domain/usecases/template_usecases.dart';
import '../../features/templates/presentation/bloc/template_form_bloc.dart';
import '../../features/templates/presentation/bloc/templates_bloc.dart';
import '../../features/payment/data/datasources/payment_remote_datasource.dart';
import '../../features/payment/data/repositories/payment_repository_impl.dart';
import '../../features/payment/domain/repositories/payment_repository.dart';
import '../../features/payment/domain/usecases/payment_usecases.dart';
import '../../features/payment/presentation/bloc/payment_bloc.dart';

final sl = GetIt.instance;

/// Wires every layer once at startup.
/// Lifetimes: Dio, datasources, repositories and use cases are lazy singletons;
/// blocs are factories (one per screen), created by BlocProvider in the router.
/// Needs `Supabase.initialize` first (main.dart); tests replace [AuthRemoteDataSource].
void initDependencies({String baseUrl = apiBaseUrl}) {
  sl.registerLazySingleton<Dio>(
    () => buildDio(baseUrl: baseUrl, accessToken: () => sl<AuthRemoteDataSource>().accessToken),
  );

  // Auth: Supabase signs in, our API knows the profile
  sl.registerLazySingleton<AuthRemoteDataSource>(() => SupabaseAuthDataSource(Supabase.instance.client.auth));
  sl.registerLazySingleton(() => MeRemoteDataSource(sl()));
  sl.registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(auth: sl(), me: sl()));
  sl.registerLazySingleton(() => WatchSignedInUsecase(sl()));
  sl.registerLazySingleton(() => SendCodeUsecase(sl()));
  sl.registerLazySingleton(() => SendReauthCodeUsecase(sl()));
  sl.registerLazySingleton(() => VerifyCodeUsecase(sl()));
  sl.registerLazySingleton(() => SignInWithPasswordUsecase(sl()));
  sl.registerLazySingleton(() => SignOutUsecase(sl()));
  sl.registerLazySingleton(() => GetMeUsecase(sl()));
  sl.registerLazySingleton(() => SaveProfileUsecase(sl()));
  sl.registerLazySingleton(() => DeleteAccountUsecase(repository: sl(), reminders: sl()));
  sl.registerFactory(() => AuthBloc(watchSignedIn: sl(), getMe: sl(), signOut: sl()));
  sl.registerFactory(() => SignInBloc(sendCode: sl(), verifyCode: sl(), signInWithPassword: sl()));
  sl.registerFactory(() => ProfileBloc(saveProfile: sl()));
  sl.registerFactory(() => DeleteAccountBloc(sendCode: sl(), verifyCode: sl(), deleteAccount: sl()));

  // Device location and links stay behind ports so tests can fake them
  sl.registerLazySingleton<DeviceLocation>(() => GeolocatorDeviceLocation());
  sl.registerLazySingleton<ExternalLauncher>(() => UrlExternalLauncher());

  // Catalog
  sl.registerLazySingleton<CatalogRemoteDataSource>(() => CatalogRemoteDataSourceImpl(sl()));
  sl.registerLazySingleton<CatalogRepository>(() => CatalogRepositoryImpl(remote: sl()));
  sl.registerLazySingleton(() => GetBagsUsecase(sl()));
  sl.registerLazySingleton(() => GetBagUsecase(sl()));
  sl.registerFactory(() => DiscoverBloc(getBags: sl(), location: sl()));
  // sl<BagDetailBloc>(param1: id, param2: bagFromTheList)
  sl.registerFactoryParam<BagDetailBloc, String, Bag?>(
    (id, initial) => BagDetailBloc(getBag: sl(), id: id, initial: initial),
  );

  // Reservations
  sl.registerLazySingleton<PickupReminders>(() => PluginPickupReminders());
  sl.registerLazySingleton(() => ReservationRemoteDataSource(sl()));
  sl.registerLazySingleton<ReservationRepository>(() => ReservationRepositoryImpl(remote: sl(), reminders: sl()));
  sl.registerLazySingleton(() => ReserveBagUsecase(sl()));
  sl.registerLazySingleton(() => GetMyReservationsUsecase(sl()));
  sl.registerLazySingleton(() => GetReservationUsecase(sl()));
  sl.registerLazySingleton(() => CancelReservationUsecase(sl()));
  sl.registerLazySingleton(() => ReportIssueUsecase(sl()));
  sl.registerLazySingleton(() => WatchReservationChangesUsecase(sl()));
  // sl<ReserveBloc>(param1: listingId)
  sl.registerFactoryParam<ReserveBloc, String, void>((id, _) => ReserveBloc(reserveBag: sl(), listingId: id));
  sl.registerLazySingleton(() => AnnounceReservationsChangedUsecase(sl()));

  // Online payment (PAYMENTS_MODE=sandbox): GET /config, VNPay checkout
  sl.registerLazySingleton(() => AppConfig(sl()));
  sl.registerLazySingleton(() => PaymentRemoteDataSource(sl()));
  sl.registerLazySingleton<PaymentRepository>(() => PaymentRepositoryImpl(remote: sl()));
  sl.registerLazySingleton(() => CheckoutUsecase(sl()));
  // sl<PaymentBloc>(param1: reservationId)
  sl.registerFactoryParam<PaymentBloc, String, void>(
    (id, _) => PaymentBloc(checkout: sl(), getTicket: sl(), announceChanged: sl(), reservationId: id),
  );
  sl.registerFactory(() => TicketsBloc(watchSignedIn: sl(), watchChanges: sl(), getMine: sl(), getMe: sl()));
  // sl<TicketBloc>(param1: id, param2: ticketAlreadyInHand)
  sl.registerFactoryParam<TicketBloc, String, Reservation?>(
    (id, initial) => TicketBloc(getOne: sl(), cancel: sl(), id: id, initial: initial),
  );

  // sl<IssueBloc>(param1: reservationId)
  sl.registerFactoryParam<IssueBloc, String, void>((id, _) => IssueBloc(report: sl(), id: id));

  // Store (seller side)
  sl.registerLazySingleton(() => StoreRemoteDataSource(sl()));
  sl.registerLazySingleton<StoreRepository>(() => StoreRepositoryImpl(remote: sl()));
  sl.registerLazySingleton(() => GetStoreUsecase(sl()));
  sl.registerFactory(() => StoreBloc(getStore: sl()));
  sl.registerLazySingleton(() => OrdersRemoteDataSource(sl()));
  sl.registerLazySingleton<OrdersRepository>(() => OrdersRepositoryImpl(remote: sl()));
  sl.registerLazySingleton(() => GetStoreOrdersUsecase(sl()));
  sl.registerLazySingleton(() => CancelOrderUsecase(sl()));
  sl.registerFactory(() => OrdersBloc(getOrders: sl(), cancelOrder: sl()));
  sl.registerLazySingleton(() => PickupRemoteDataSource(sl()));
  sl.registerLazySingleton<PickupRepository>(() => PickupRepositoryImpl(remote: sl()));
  sl.registerLazySingleton(() => VerifyPickupUsecase(sl()));
  sl.registerLazySingleton(() => ConfirmPickupUsecase(sl()));
  // sl<PickupBloc>(param1: storeId)
  sl.registerFactoryParam<PickupBloc, String, void>(
    (storeId, _) => PickupBloc(verify: sl(), confirm: sl(), storeId: storeId),
  );

  // Revenue (store owners)
  sl.registerLazySingleton(() => RevenueRemoteDataSource(sl()));
  sl.registerLazySingleton<RevenueRepository>(() => RevenueRepositoryImpl(remote: sl()));
  sl.registerLazySingleton(() => GetRevenueUsecase(sl()));
  // sl<RevenueBloc>(param1: storeId)
  sl.registerFactoryParam<RevenueBloc, String, void>((storeId, _) => RevenueBloc(getRevenue: sl(), storeId: storeId));

  // Bag templates (store members read, owners edit)
  sl.registerLazySingleton<PhotoPicker>(() => ImagePickerPhotoPicker());
  sl.registerLazySingleton(() => TemplateRemoteDataSource(sl()));
  sl.registerLazySingleton<TemplateRepository>(() => TemplateRepositoryImpl(remote: sl()));
  sl.registerLazySingleton(() => GetTemplatesUsecase(sl()));
  sl.registerLazySingleton(() => SaveTemplateUsecase(sl()));
  sl.registerLazySingleton(() => SetTemplateArchivedUsecase(sl()));
  sl.registerLazySingleton(() => UploadTemplatePhotoUsecase(sl()));
  // sl<TemplatesBloc>(param1: storeId)
  sl.registerFactoryParam<TemplatesBloc, String, void>((storeId, _) => TemplatesBloc(getTemplates: sl(), storeId: storeId));
  // Daily schedule (store members read, owners change)
  sl.registerLazySingleton(() => ScheduleRemoteDataSource(sl()));
  sl.registerLazySingleton<ScheduleRepository>(() => ScheduleRepositoryImpl(remote: sl()));
  sl.registerLazySingleton(() => GetScheduleUsecase(sl()));
  sl.registerLazySingleton(() => SaveListingUsecase(sl()));
  sl.registerLazySingleton(() => SetListingPausedUsecase(sl()));
  sl.registerLazySingleton(() => CopyPreviousDayUsecase(sl()));
  // sl<ScheduleBloc>(param1: storeId)
  sl.registerFactoryParam<ScheduleBloc, String, void>(
    (storeId, _) => ScheduleBloc(getSchedule: sl(), getTemplates: sl(), save: sl(), setPaused: sl(), copy: sl(), storeId: storeId),
  );
  // sl<TemplateFormBloc>(param1: storeId, param2: template or null)
  sl.registerFactoryParam<TemplateFormBloc, String, BagTemplate?>(
    (storeId, initial) => TemplateFormBloc(save: sl(), uploadPhoto: sl(), setArchived: sl(), storeId: storeId, initial: initial),
  );

  // Store application (a buyer asks to become a seller)
  sl.registerLazySingleton(() => ApplicationDraft());
  sl.registerLazySingleton(() => ApplicationRemoteDataSource(sl()));
  sl.registerLazySingleton<ApplicationRepository>(() => ApplicationRepositoryImpl(remote: sl()));
  sl.registerLazySingleton(() => SubmitApplicationUsecase(sl()));
  sl.registerLazySingleton(() => GetLatestApplicationUsecase(sl()));
  sl.registerFactory(() => ApplyBloc(submit: sl()));
  sl.registerFactory(() => ApplicationBloc(getLatest: sl()));
}
