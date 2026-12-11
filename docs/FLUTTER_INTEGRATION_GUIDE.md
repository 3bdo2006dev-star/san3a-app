# HIRAFY — Flutter Integration Guide (For Integration Developer)

## 1. Base Configuration & Required Headers
- **REST Base URL**: `https://<api-host>/api/v1` (Local: `http://10.0.2.2:3000/api/v1` on Android Emulator, `http://localhost:3000/api/v1` on iOS Simulator)
- **WebSocket URL**: `wss://<api-host>` (Socket.IO v4)
- **Swagger UI**: `http://localhost:3000/api/docs`
- **Headers**:
  - `Accept: application/json`
  - `Accept-Language: en` or `ar` (synced with the user's selected App Language)
  - `Authorization: Bearer <access_token>` (on protected routes)

---

## 2. Secure Token Storage & Dio Interceptor
Store `access_token` and `refresh_token` in `flutter_secure_storage` (never `SharedPreferences`).

```dart
class AuthInterceptor extends Interceptor {
  final FlutterSecureStorage storage;
  final Dio dio;

  AuthInterceptor(this.storage, this.dio);

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final token = await storage.read(key: 'access_token');
    final lang = await storage.read(key: 'app_locale') ?? 'en';
    options.headers['Accept-Language'] = lang;
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 401 &&
        err.response?.data?['error']?['code'] == 'TOKEN_INVALID') {
      final refreshToken = await storage.read(key: 'refresh_token');
      if (refreshToken != null) {
        try {
          final res = await dio.post('/auth/refresh', data: {'refresh_token': refreshToken});
          final newAccess = res.data['data']['access_token'];
          final newRefresh = res.data['data']['refresh_token'];
          await storage.write(key: 'access_token', value: newAccess);
          await storage.write(key: 'refresh_token', value: newRefresh);
          err.requestOptions.headers['Authorization'] = 'Bearer $newAccess';
          return handler.resolve(await dio.fetch(err.requestOptions));
        } catch (_) {
          await storage.deleteAll();
        }
      }
    }
    handler.next(err);
  }
}
```

---

## 3. Standard Response & Dart Model Example

```dart
class ApiResponse<T> {
  final bool success;
  final String? message;
  final T? data;

  ApiResponse({required this.success, this.message, this.data});
}

class UserModel {
  final int uId;
  final String firstName;
  final String lastName;
  final String? phone;
  final String? email;
  final String role;
  final String status;
  final int? srId;

  UserModel({
    required this.uId,
    required this.firstName,
    required this.lastName,
    this.phone,
    this.email,
    required this.role,
    required this.status,
    this.srId,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        uId: (json['u_id'] as num).toInt(),
        firstName: json['u_f_name'] as String,
        lastName: json['u_l_name'] as String,
        phone: json['u_phone'] as String?,
        email: json['u_email'] as String?,
        role: json['u_role'] as String,
        status: json['u_status'] as String,
        srId: (json['sr_id'] as num?)?.toInt(),
      );
}
```

---

## 4. Multipart File Upload Example (Provider ID / Proof of Work)
```dart
final formData = FormData.fromMap({
  'pd_doc_type': 'national_id_front',
  'file': await MultipartFile.fromFile(filePath, filename: 'id.jpg'),
});
await dio.post('/provider/documents', data: formData);
```

---

## 5. Socket.IO Connection (`socket_io_client`)
```dart
final socket = io('https://<api-host>', OptionBuilder()
  .setTransports(['websocket'])
  .setAuth({'token': accessToken})
  .build());

socket.onConnect((_) {
  socket.emitWithAck('conversation:join', {'conv_id': convId}, ack: (res) {});
});
socket.on('message:new', (data) { /* append message */ });
socket.on('booking:status_changed', (data) { /* refresh booking state */ });
socket.on('notification:new', (data) { /* show in-app banner */ });
```

See [API_CONTRACT.md](file:///c:/Users/LOGHAT%20ELASR/OneDrive/Desktop/srs/SRS-Project/docs/API_CONTRACT.md) and [REALTIME_EVENT_CONTRACT.md](file:///c:/Users/LOGHAT%20ELASR/OneDrive/Desktop/srs/SRS-Project/docs/REALTIME_EVENT_CONTRACT.md) for all endpoints and payloads.
