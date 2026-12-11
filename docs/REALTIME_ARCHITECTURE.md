# HIRAFY — Real-Time & Notifications Architecture

*(All event names and payloads conform strictly to [REALTIME_EVENT_CONTRACT.md](file:///c:/Users/LOGHAT%20ELASR/OneDrive/Desktop/srs/SRS-Project/docs/REALTIME_EVENT_CONTRACT.md).)*

## 1. Transport & Authentication
- **Engine**: **Socket.IO v4** attached to the Express HTTP server.
- **Handshake Auth**: `auth: { token: "<access_jwt>" }`. Invalid/expired tokens fail with `connect_error`.
- **Rooms**: Auto-joins `user:{u_id}` and `provider:{sr_id}` (if provider). Joining `conversation:{conv_id}` requires `conversation_participants` membership.

## 2. Chat Persistence & Deduplication
- Both `POST /api/v1/conversations/:convId/messages` and Socket.IO `message:send` call the same `ChatService.sendMessage()` with `client_temp_id` (UUID).
- `ChatService` checks Redis `chat:idempotency:{u_id}:{client_temp_id}` (TTL 5 min) so retries never create duplicate `message` rows or duplicate `message:new` / `notification:new` broadcasts.
- `message:new` and `notification:new` are emitted **only after** the PostgreSQL `COMMIT` succeeds.

## 3. Booking, Call Signaling & Push Notifications
- **Booking & Requests**: `request:new` and `booking:status_changed` are emitted post-commit from `BookingService` / `RequestService`.
- **Voice Call Signaling**: Ephemeral WebRTC signaling (`call:initiate`, `call:incoming`, `call:accept`, `call:accepted`, `call:reject`, `call:rejected`, `call:ice_candidate`, `call:end`, `call:ended`) gated by active `booking` participation.
- **Push Notifications**: Every key event inserts into `notification` (`not_id`, `u_id`, `not_type`, `not_title`, `not_body`, `not_data`, `not_is_read`) and dispatches via abstracted `PushNotificationService` (FCM in production; no-op/log in dev/test).
