import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/token_store.dart';
import '../../../core/auth/zoho_auth_service.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/zoho_api_client.dart';
import '../data/mock_crm_repository.dart';
import '../data/zoho_crm_repository.dart';
import '../domain/crm_record.dart';
import '../domain/crm_repository.dart';

final appConfigProvider = Provider<AppConfig>(
  (_) => AppConfig.fromEnvironment(),
);

final tokenStoreProvider = Provider<TokenStore>((_) => SecureTokenStore());

final authServiceProvider = Provider<ZohoAuthService>(
  (ref) => ZohoAuthService(
    config: ref.watch(appConfigProvider),
    store: ref.watch(tokenStoreProvider),
  ),
);

/// Mock or live, decided once from configuration.
final crmRepositoryProvider = Provider<CrmRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  if (config.useMock) return MockCrmRepository();
  return ZohoCrmRepository(ZohoApiClient(ref.watch(authServiceProvider)));
});

/// Whether a refresh token exists (always true in mock mode).
class ConnectionController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    if (ref.watch(appConfigProvider).useMock) return true;
    return ref.watch(authServiceProvider).isConnected;
  }

  Future<void> connect(String grantCode) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(authServiceProvider).exchangeGrantCode(grantCode);
      return true;
    });
  }

  Future<void> disconnect() async {
    await ref.read(authServiceProvider).signOut();
    state = const AsyncData(false);
  }
}

final connectionProvider = AsyncNotifierProvider<ConnectionController, bool>(
  ConnectionController.new,
);

class RecordListState {
  const RecordListState({
    this.items = const [],
    this.loading = false,
    this.hasMore = false,
    this.page = 0,
    this.query = '',
    this.error,
  });
  final List<CrmRecord> items;
  final bool loading;
  final bool hasMore;
  final int page;
  final String query;
  final String? error;

  RecordListState copyWith({
    List<CrmRecord>? items,
    bool? loading,
    bool? hasMore,
    int? page,
    String? query,
    String? error,
    bool clearError = false,
  }) => RecordListState(
    items: items ?? this.items,
    loading: loading ?? this.loading,
    hasMore: hasMore ?? this.hasMore,
    page: page ?? this.page,
    query: query ?? this.query,
    error: clearError ? null : (error ?? this.error),
  );
}

/// Paged list + search for one module.
class RecordListController extends Notifier<RecordListState> {
  RecordListController(this.module);
  final CrmModule module;
  Timer? _debounce;
  int _generation = 0; // drops responses from superseded requests

  @override
  RecordListState build() {
    ref.onDispose(() => _debounce?.cancel());
    Future.microtask(refresh);
    return const RecordListState(loading: true);
  }

  CrmRepository get _repo => ref.read(crmRepositoryProvider);

  Future<void> refresh() => _load(1);

  Future<void> loadMore() async {
    if (state.loading || !state.hasMore) return;
    await _load(state.page + 1);
  }

  /// Debounced so we do not call the API on every keystroke.
  void setQuery(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      state = state.copyWith(query: query.trim());
      _load(1);
    });
  }

  Future<void> _load(int page) async {
    final gen = ++_generation;
    state = state.copyWith(loading: true, clearError: true);
    try {
      final q = state.query;
      final result = q.isEmpty
          ? await _repo.list(module, page: page)
          : await _repo.search(module, q, page: page);
      if (gen != _generation) return;
      state = state.copyWith(
        items: page == 1 ? result.items : [...state.items, ...result.items],
        loading: false,
        hasMore: result.hasMore,
        page: page,
      );
    } catch (e) {
      if (gen != _generation) return;
      state = state.copyWith(loading: false, error: e.toString());
    }
  }

  void prepend(CrmRecord r) =>
      state = state.copyWith(items: [r, ...state.items]);
}

final recordListProvider =
    NotifierProvider.family<RecordListController, RecordListState, CrmModule>(
      RecordListController.new,
    );

final recordDetailProvider =
    FutureProvider.family<CrmRecord, ({CrmModule module, String id})>(
      (ref, key) => ref.read(crmRepositoryProvider).getById(key.module, key.id),
    );
