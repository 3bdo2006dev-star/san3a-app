import 'package:material_ui/material_ui.dart';

import '../core/location/picked_location.dart';
import '../core/network/token_storage.dart';
import '../data/mock/mock_account_data.dart';
import '../data/models/account_models.dart';
import '../data/models/app_user.dart';
import '../data/repositories/account_repository.dart';

class LanguageOption {
  const LanguageOption(this.label, this.locale);

  final String label;
  final Locale locale;
}

/// Single source of truth for the account module (profile, saved providers,
/// saved addresses, settings).
class AccountController extends ChangeNotifier {
  AccountController._();

  static final AccountController instance = AccountController._();

  static const List<LanguageOption> languages = <LanguageOption>[
    LanguageOption('English', Locale('en')),
    LanguageOption('العربية', Locale('ar')),
  ];

  final ApiAccountRepository _apiRepo = ApiAccountRepository.instance;

  AppUser? _user;
  UserProfile _profile = MockAccountData.profile;
  final List<SavedProvider> _saved = <SavedProvider>[];
  final List<SavedAddress> _addresses = <SavedAddress>[];
  Locale _locale = const Locale('en');
  PickedLocation? _currentLocation;
  bool _pushEnabled = true;
  bool _bookingUpdates = true;
  bool _isLoading = false;

  AppUser? get currentUser => _user;
  int? get currentUserId => _user?.numericId ?? _profile.uId;
  int? get currentProviderSrId => _user?.srId ?? _profile.srId;
  UserProfile get profile => _profile;
  List<SavedProvider> get savedProviders =>
      List<SavedProvider>.unmodifiable(_saved);
  List<SavedAddress> get addresses =>
      List<SavedAddress>.unmodifiable(_addresses);
  Locale get locale => _locale;
  PickedLocation? get currentLocation => _currentLocation;
  bool get pushEnabled => _pushEnabled;
  bool get bookingUpdates => _bookingUpdates;
  bool get isLoading => _isLoading;

  String get languageLabel => languages
      .firstWhere(
        (LanguageOption l) => l.locale.languageCode == _locale.languageCode,
        orElse: () => languages.first,
      )
      .label;

  Future<void> initLocale() async {
    final String code = await TokenStorage.instance.getLocaleCode();
    if (code == 'ar' || code == 'en') {
      _locale = Locale(code);
      notifyListeners();
    }
  }

  void syncFromUser(AppUser user) {
    _user = user;
    final List<String> parts = user.fullName.trim().split(RegExp(r'\s+'));
    final String first = parts.isNotEmpty ? parts.first : user.fullName;
    final String last = parts.length > 1 ? parts.sublist(1).join(' ') : '';
    _profile = UserProfile(
      uId: user.numericId,
      srId: user.srId,
      firstName: first,
      lastName: last,
      phone: user.phone,
      email: user.email,
      profileImage: user.profileImage,
      role: user.role == UserRole.provider
          ? 'Verified Service Provider'
          : 'Customer',
    );
    notifyListeners();
  }

  Future<void> loadFromBackend() async {
    _isLoading = true;
    notifyListeners();
    try {
      final UserProfile me = await _apiRepo.getMe();
      _profile = me;
      final List<SavedAddress> addrs = await _apiRepo.getAddresses();
      _addresses
        ..clear()
        ..addAll(addrs);
      if (_currentLocation == null && addrs.isNotEmpty) {
        final SavedAddress first = addrs.first;
        _currentLocation = PickedLocation(
          latitude: first.latitude ?? 31.184512,
          longitude: first.longitude ?? 30.521044,
          addressLine: first.addressLine,
          area: first.area,
          city: first.city,
          formattedAddress: first.displaySummary,
        );
      }

      if (_user?.role != UserRole.provider &&
          me.role != 'Verified Service Provider') {
        try {
          final List<SavedProvider> favs = await _apiRepo.getFavorites();
          _saved
            ..clear()
            ..addAll(favs);
        } catch (_) {
          // Ignore favorites error if user is not customer.
        }
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateProfileRemote({
    required String fullName,
    required String phone,
    required String email,
  }) async {
    final UserProfile updated = await _apiRepo.updateMe(
      fullName: fullName,
      phone: phone,
      email: email,
    );
    _profile = updated.copyWith(srId: _profile.srId);
    notifyListeners();
  }

  void setCurrentLocation(PickedLocation location) {
    _currentLocation = location;
    notifyListeners();
  }

  void updateProfile(UserProfile profile) {
    _profile = profile;
    notifyListeners();
  }

  bool isSaved(String providerId) =>
      _saved.any((SavedProvider p) => p.id == providerId);

  Future<void> toggleSavedRemote(SavedProvider provider, {int? prsId}) async {
    final int? targetPrsId = prsId ?? provider.prsId;
    if (isSaved(provider.id)) {
      if (targetPrsId != null) {
        await _apiRepo.removeFavorite(targetPrsId);
      }
      _saved.removeWhere((SavedProvider p) => p.id == provider.id);
    } else {
      if (targetPrsId != null) {
        await _apiRepo.addFavorite(targetPrsId);
      }
      _saved.add(provider);
    }
    notifyListeners();
  }

  void saveProvider(SavedProvider provider) {
    if (isSaved(provider.id)) return;
    _saved.add(provider);
    notifyListeners();
  }

  void unsaveProvider(String providerId) {
    _saved.removeWhere((SavedProvider p) => p.id == providerId);
    notifyListeners();
  }

  void toggleSaved(SavedProvider provider) {
    if (isSaved(provider.id)) {
      unsaveProvider(provider.id);
    } else {
      saveProvider(provider);
    }
  }

  Future<SavedAddress> addAddressRemote({
    required String label,
    required String addressLine,
    required String area,
    required String city,
    double? lat,
    double? lng,
  }) async {
    final SavedAddress created = await _apiRepo.createAddress(
      label: label,
      addressLine: addressLine,
      area: area,
      city: city,
      lat: lat,
      lng: lng,
    );
    _addresses.insert(0, created);
    notifyListeners();
    return created;
  }

  Future<void> removeAddressRemote(String id) async {
    final int? adId = int.tryParse(id);
    if (adId != null) {
      await _apiRepo.deleteAddress(adId);
    }
    _addresses.removeWhere((SavedAddress a) => a.id == id);
    notifyListeners();
  }

  void addAddress(SavedAddress address) {
    _addresses.add(address);
    notifyListeners();
  }

  void removeAddress(String id) {
    _addresses.removeWhere((SavedAddress a) => a.id == id);
    notifyListeners();
  }

  void setLocale(Locale locale) {
    _locale = locale;
    TokenStorage.instance.saveLocaleCode(locale.languageCode);
    notifyListeners();
  }

  void setPushEnabled(bool value) {
    _pushEnabled = value;
    notifyListeners();
  }

  void setBookingUpdates(bool value) {
    _bookingUpdates = value;
    notifyListeners();
  }

  void clearSession() {
    _user = null;
    _profile = MockAccountData.profile;
    _saved.clear();
    _addresses.clear();
    notifyListeners();
  }
}
