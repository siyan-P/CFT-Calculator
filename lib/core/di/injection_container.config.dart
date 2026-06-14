// GENERATED CODE - DO NOT MODIFY BY HAND

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;

import '../../data/local/dao/entry_dao.dart' as _i514;
import '../../data/local/dao/pricing_dao.dart' as _i1025;
import '../../data/local/dao/session_dao.dart' as _i602;
import '../../data/remote/repositories/auth_repository_impl.dart' as _i836;
import '../../data/remote/repositories/session_repository_impl.dart' as _i798;
import '../../data/services/export_service.dart' as _i496;
import '../../domain/repositories/i_auth_repository.dart' as _i841;
import '../../domain/repositories/i_session_repository.dart' as _i652;
import '../../presentation/auth/bloc/auth_bloc.dart' as _i476;
import '../../presentation/entry/bloc/entry_bloc.dart' as _i987;
import '../../presentation/export/bloc/export_bloc.dart' as _i9;
import '../../presentation/history/bloc/history_bloc.dart' as _i1045;
import '../../presentation/review/bloc/review_bloc.dart' as _i591;
import '../../presentation/shared/theme/theme_bloc.dart' as _i923;

extension GetItInjectableX on _i174.GetIt {
// initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(
      this,
      environment,
      environmentFilter,
    );
    gh.factory<_i514.EntryDao>(() => _i514.EntryDao());
    gh.factory<_i1025.PricingDao>(() => _i1025.PricingDao());
    gh.factory<_i602.SessionDao>(() => _i602.SessionDao());
    gh.singleton<_i923.ThemeBloc>(() => _i923.ThemeBloc());
    gh.lazySingleton<_i496.ExportService>(() => _i496.ExportService());
    gh.lazySingleton<_i841.IAuthRepository>(() => _i836.AuthRepositoryImpl());
    gh.lazySingleton<_i652.ISessionRepository>(
        () => _i798.SessionRepositoryImpl());
    gh.factory<_i1045.HistoryBloc>(() => _i1045.HistoryBloc(
          sessionDao: gh<_i602.SessionDao>(),
          entryDao: gh<_i514.EntryDao>(),
          pricingDao: gh<_i1025.PricingDao>(),
          sessionRepository: gh<_i652.ISessionRepository>(),
        ));
    gh.factory<_i591.ReviewBloc>(() => _i591.ReviewBloc(
          sessionDao: gh<_i602.SessionDao>(),
          entryDao: gh<_i514.EntryDao>(),
          pricingDao: gh<_i1025.PricingDao>(),
        ));
    gh.factory<_i9.ExportBloc>(() => _i9.ExportBloc(
          sessionDao: gh<_i602.SessionDao>(),
          entryDao: gh<_i514.EntryDao>(),
          pricingDao: gh<_i1025.PricingDao>(),
          exportService: gh<_i496.ExportService>(),
          sessionRepository: gh<_i652.ISessionRepository>(),
          authRepository: gh<_i841.IAuthRepository>(),
        ));
    gh.factory<_i987.EntryBloc>(() => _i987.EntryBloc(
          sessionDao: gh<_i602.SessionDao>(),
          entryDao: gh<_i514.EntryDao>(),
        ));
    gh.lazySingleton<_i476.AuthBloc>(
        () => _i476.AuthBloc(authRepository: gh<_i841.IAuthRepository>()));
    return this;
  }
}
