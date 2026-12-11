import 'package:flutter/foundation.dart';

import '../data/models/home_data.dart';
import '../data/models/technician.dart';
import '../data/repositories/home_repository.dart';

enum HomeStatus { loading, ready, error }

class HomeController extends ChangeNotifier {
  HomeController(this._repository);

  final HomeRepository _repository;

  HomeStatus _status = HomeStatus.loading;
  HomeData? _data;
  String _query = '';
  String? _categoryId;
  bool _disposed = false;

  HomeStatus get status => _status;
  HomeData? get data => _data;
  String? get categoryId => _categoryId;
  bool get hasFilters => _query.isNotEmpty || _categoryId != null;

  List<Technician> get visibleTechnicians {
    final String query = _query.toLowerCase();
    final List<Technician> result = <Technician>[
      for (final Technician t in _data?.technicians ?? const <Technician>[])
        if ((_categoryId == null || t.categoryId == _categoryId) &&
            (t.name.toLowerCase().contains(query) ||
                t.profession.toLowerCase().contains(query)))
          t,
    ];
    result.sort((Technician a, Technician b) => a.distanceKm.compareTo(b.distanceKm));
    return result;
  }

  Future<void> load() async {
    if (_data == null) {
      _status = HomeStatus.loading;
      _notify();
    }
    try {
      _data = await _repository.fetchHome();
      _status = HomeStatus.ready;
    } on Exception {
      _status = _data == null ? HomeStatus.error : HomeStatus.ready;
    }
    _notify();
  }

  void search(String value) {
    _query = value.trim();
    _notify();
  }

  void toggleCategory(String id) {
    _categoryId = _categoryId == id ? null : id;
    _notify();
  }

  void selectCategory(String? id) {
    if (_categoryId == id) return;
    _categoryId = id;
    _notify();
  }

  void clearFilters() {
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
