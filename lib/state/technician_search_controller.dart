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
  String _query = '';
  String? _categoryId;
  bool _disposed = false;

  SearchStatus get status => _status;
  List<ServiceCategory> get categories =>
      _data?.categories ?? const <ServiceCategory>[];
  String get query => _query;
  String? get categoryId => _categoryId;
  bool get hasCriteria => _query.isNotEmpty || _categoryId != null;

  List<Technician> get results {
    if (!hasCriteria) return const <Technician>[];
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
    _notify();
  }

  void toggleCategory(String id) {
    _categoryId = _categoryId == id ? null : id;
    _notify();
  }

  void clear() {
    _query = '';
    _categoryId = null;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
