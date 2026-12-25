// Unit tests for lib/state/technician_search_controller.dart using a fake repository.
// Run: flutter test testing/flutter/unit/technician_search_controller_test.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:san3a/data/models/home_data.dart';
import 'package:san3a/data/models/offer.dart';
import 'package:san3a/data/models/service_category.dart';
import 'package:san3a/data/models/technician.dart';
import 'package:san3a/data/repositories/home_repository.dart';
import 'package:san3a/state/technician_search_controller.dart';

ServiceCategory _cat(String id, String name) =>
    ServiceCategory(id: id, name: name, icon: Icons.handyman_rounded);

Technician _tech(String id, String name, String cat, double km) => Technician(
      id: id,
      name: name,
      categoryId: cat,
      profession: cat,
      rating: 4.5,
      reviewCount: 3,
      distanceKm: km,
      inspectionFee: 100,
      isVerified: true,
      isAvailable: true,
    );

final HomeData _data = HomeData(
  location: 'Cairo',
  categories: <ServiceCategory>[
    _cat('plumbing', 'Plumbing'),
    _cat('cleaning', 'Cleaning')
  ],
  offers: const <Offer>[],
  technicians: <Technician>[
    _tech('1', 'Ahmed Plumber', 'plumbing', 4.0),
    _tech('2', 'Sara Cleaner', 'cleaning', 1.5),
    _tech('3', 'Mostafa Pipe', 'plumbing', 2.5),
  ],
);

class _FakeHomeRepository implements HomeRepository {
  _FakeHomeRepository({this.shouldFail = false});
  final bool shouldFail;

  @override
  Future<HomeData> fetchHome() async {
    if (shouldFail) throw Exception('network down');
    return _data;
  }

  @override
  Technician? findTechnicianById(String id) =>
      _data.technicians.where((Technician t) => t.id == id).firstOrNull;
}

void main() {
  test('load() sets ready and exposes categories', () async {
    final TechnicianSearchController c =
        TechnicianSearchController(_FakeHomeRepository());
    expect(c.status, SearchStatus.loading);
    await c.load();
    expect(c.status, SearchStatus.ready);
    expect(c.categories, hasLength(2));
  });

  test('load() sets error when the repository throws', () async {
    final TechnicianSearchController c =
        TechnicianSearchController(_FakeHomeRepository(shouldFail: true));
    await c.load();
    expect(c.status, SearchStatus.error);
  });

  test('no criteria returns no results', () async {
    final TechnicianSearchController c =
        TechnicianSearchController(_FakeHomeRepository());
    await c.load();
    expect(c.hasCriteria, isFalse);
    expect(c.results, isEmpty);
  });

  test('query filters by name/profession and sorts by distance', () async {
    final TechnicianSearchController c =
        TechnicianSearchController(_FakeHomeRepository());
    await c.load();
    c.setQuery('mostafa');
    expect(c.results.map((Technician t) => t.id), <String>['3']);
    c.setQuery('plumber OR pipe');
    expect(c.results, isEmpty); // every word must match
    c.setQuery('');
    c.setQuery('a'); // matches all three names
    expect(c.results.map((Technician t) => t.id).toList(),
        <String>['2', '3', '1']);
  });

  test('toggleCategory filters and toggles off', () async {
    final TechnicianSearchController c =
        TechnicianSearchController(_FakeHomeRepository());
    await c.load();
    c.setQuery('a');
    c.toggleCategory('plumbing');
    expect(c.categoryId, 'plumbing');
    expect(c.results.map((Technician t) => t.id).toList(), <String>['3', '1']);
    c.toggleCategory('plumbing');
    expect(c.categoryId, isNull);
  });

  test('clear() resets query and category', () async {
    final TechnicianSearchController c =
        TechnicianSearchController(_FakeHomeRepository());
    await c.load();
    c.setQuery('x');
    c.toggleCategory('cleaning');
    c.clear();
    expect(c.query, isEmpty);
    expect(c.categoryId, isNull);
    expect(c.hasCriteria, isFalse);
  });
}
