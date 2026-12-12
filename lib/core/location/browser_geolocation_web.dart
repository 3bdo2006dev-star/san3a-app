import 'dart:async';
import 'dart:js_interop';

@JS('navigator.geolocation')
external _Geolocation? get _geolocation;

extension type _Geolocation(JSObject _) implements JSObject {
  external void getCurrentPosition(
    JSFunction success,
    JSFunction error,
    _PositionOptions options,
  );
}

extension type _PositionOptions._(JSObject _) implements JSObject {
  external factory _PositionOptions({
    bool enableHighAccuracy,
    int timeout,
    int maximumAge,
  });
}

extension type _Geoposition(JSObject _) implements JSObject {
  external _Coordinates get coords;
}

extension type _Coordinates(JSObject _) implements JSObject {
  external double get latitude;
  external double get longitude;
}

Future<(double, double)?> getBrowserCoordinates() async {
  final _Geolocation? geo = _geolocation;
  if (geo == null) return null;

  final Completer<(double, double)?> completer =
      Completer<(double, double)?>();

  void onSuccess(_Geoposition pos) {
    if (!completer.isCompleted) {
      completer.complete((pos.coords.latitude, pos.coords.longitude));
    }
  }

  void onError(JSAny? _) {
    if (!completer.isCompleted) {
      completer.complete(null);
    }
  }

  try {
    geo.getCurrentPosition(
      onSuccess.toJS,
      onError.toJS,
      _PositionOptions(
        enableHighAccuracy: true,
        timeout: 6000,
        maximumAge: 30000,
      ),
    );
  } catch (_) {
    if (!completer.isCompleted) completer.complete(null);
  }

  return completer.future.timeout(
    const Duration(seconds: 7),
    onTimeout: () => null,
  );
}
