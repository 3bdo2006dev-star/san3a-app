import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/models/home_data.dart';
import '../data/models/service_category.dart';
import '../data/models/technician.dart';
import '../data/repositories/home_repository.dart';

enum SearchStatus { loading, ready, error }

class TechnicianSearchController extends ChangeNotifier {
  TechnicianSearchController(this._repository);

  final HomeRepository _repository;

  SearchStatus _status = SearchStatus.loading;
  HomeData? _data;
  List<Technician>? _remoteResults;
  bool _isSearchingRemote = false;
  Timer? _debounce;
  String _query = '';
  String? _categoryId;
  bool _disposed = false;

  SearchStatus get status => _status;
  List<ServiceCategory> get categories =>
      _data?.categories ?? const <ServiceCategory>[];
  String get query => _query;
  String? get categoryId => _categoryId;
  bool get hasCriteria => _query.isNotEmpty || _categoryId != null;
  bool get isSearching => _isSearchingRemote;

  List<Technician> get results {
    if (!hasCriteria) return const <Technician>[];
    if (_remoteResults != null) return _remoteResults!;

    final List<String> words = _query.toLowerCase().split(RegExp(r'\s+'))
      ..removeWhere((String word) => word.isEmpty);

    final List<Technician> found = <Technician>[
      for (final Technician t in _data?.technicians ?? const <Technician>[])
        if ((_categoryId == null || t.categoryId == _categoryId) &&
            _matches(t, words))
          t,
    ];
    found.sort((Technician a, Technician b) => a.distanceKm.compareTo(b.distanceKm));
    return found;
  }

  bool _matches(Technician technician, List<String> words) {
    final String haystack =
        '${technician.name} ${technician.profession} '
                '${_categoryName(technician.categoryId)}'
            .toLowerCase();
    return words.every(haystack.contains);
  }

  String _categoryName(String id) {
    for (final ServiceCategory category in categories) {
      if (category.id == id) return category.name;
    }
    return '';
  }

  Future<void> load() async {
    _status = SearchStatus.loading;
    _notify();
    try {
      _data = await _repository.fetchHome();
      _status = SearchStatus.ready;
    } on Exception {
      _status = SearchStatus.error;
    }
    _notify();
  }

  void setQuery(String value) {
    _query = value.trim();
    _scheduleRemoteSearch();
    _notify();
  }

  void toggleCategory(String id) {
    _categoryId = _categoryId == id ? null : id;
    _scheduleRemoteSearch(immediate: true);
    _notify();
  }

  void clear() {
    _debounce?.cancel();
    _query = '';
    _categoryId = null;
    _remoteResults = null;
    _isSearchingRemote = false;
    _notify();
  }

  void _scheduleRemoteSearch({bool immediate = false}) {
    _debounce?.cancel();
    final HomeRepository repo = _repository;
    if (repo is! ApiHomeRepository) return;
    if (!hasCriteria) {
      _remoteResults = null;
      _isSearchingRemote = false;
      return;
    }
    if (immediate) {
      _runRemoteSearch(repo);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _runRemoteSearch(repo);
    });
  }

  Future<void> _runRemoteSearch(ApiHomeRepository repo) async {
    final String snapshotQuery = _query;
    final String? snapshotCat = _categoryId;
    _isSearchingRemote = true;
    _notify();
    try {
      final List<Technician> list = await repo.fetchProviders(
        categorySlug: snapshotCat,
        search: snapshotQuery.isNotEmpty ? snapshotQuery : null,
        limit: 40,
      );
      if (_disposed || snapshotQuery != _query || snapshotCat != _categoryId) {
        return;
      }
      _remoteResults = list;
    } catch (_) {
      // Keep local fallback results if network search fails
    } finally {
      if (!_disposed && snapshotQuery == _query && snapshotCat == _categoryId) {
        _isSearchingRemote = false;
        _notify();
      }
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _disposed = true;
    super.dispose();
  }
}
