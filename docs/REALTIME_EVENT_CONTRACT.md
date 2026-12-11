# HIRAFY — Unified Real-Time Event Contract (Socket.IO)

This is the single source of truth for all WebSocket event names, payloads, acknowledgments, and error events.

## 1. Connection & Authentication
- **Endpoint**: `wss://<host>` (Socket.IO v4)
- **Handshake**: `auth: { "token": "<access_jwt>" }`
- **On Invalid/Expired Token**: Server rejects connection with `connect_error` (`{ "code": "UNAUTHORIZED", "message": "Invalid or expired token" }`).
- **Auto-Joined Rooms on Connect**: `user:{u_id}` and (if `u_role === 'provider'`) `provider:{sr_id}`.
- **Reconnection**: Flutter client reconnects with fresh `access_token`, re-emits `conversation:join` for any open chat screen, and fetches missed messages via `GET /api/v1/conversations/:convId/messages?after_mes_id=...`.

---

## 2. Chat Messaging Architecture (REST + Socket.IO Without Duplicates)
- **Single Source of Persistence**:
  - Client may send messages via **either** `POST /api/v1/conversations/:convId/messages` **or** Socket.IO `message:send`.
  - Both paths execute the same `ChatService.sendMessage()` with an optional `client_temp_id` (UUID).
  - **Idempotency**: `ChatService` caches `chat:idempotency:{u_id}:{client_temp_id}` in Redis (TTL 5 min). If a retry arrives with the same `client_temp_id`, the existing `mes_id` is returned and **not** re-inserted or re-broadcast.
  - Only after `INSERT INTO message` commits does the server emit `message:new` to `conversation:{conv_id}` and `notification:new` to offline/non-room participants.

---

## 3. Unified Event Catalog

| Event Name | Direction | Payload | Ack / Side Effect |
|---|---|---|---|
| `conversation:join` | Client -> Server | `{ "conv_id": 15 }` | Ack `{ "ok": true }` or `{ "ok": false, "error": "FORBIDDEN" }` |
| `conversation:leave` | Client -> Server | `{ "conv_id": 15 }` | Leaves room |
| `message:send` | Client -> Server | `{ "conv_id": 15, "mes_message": "On my way", "mes_message_type": "text", "mes_media_url": null, "client_temp_id": "uuid" }` | Ack `{ "ok": true, "data": { ...message } }` |
| `message:new` | Server -> Clients | `{ "mes_id": 901, "conv_id": 15, "u_id": 45, "mes_message": "On my way", "mes_message_type": "text", "mes_media_url": null, "mes_created_at": "...", "mes_read_at": null, "client_temp_id": "uuid" }` | Emitted post-commit |
| `message:read` | Client -> Server | `{ "conv_id": 15, "up_to_mes_id": 901 }` | Updates `mes_read_at = NOW()` |
| `message:read_ack` | Server -> Clients | `{ "conv_id": 15, "reader_u_id": 101, "up_to_mes_id": 901, "read_at": "..." }` | Updates `✓✓` in UI |
| `typing:start` | Client <-> Clients | `{ "conv_id": 15, "u_id": 45 }` | Ephemeral |
| `typing:stop` | Client <-> Clients | `{ "conv_id": 15, "u_id": 45 }` | Ephemeral |
| `request:new` | Server -> Providers | `{ "seq_id": 50, "se_id": 2, "seq_description": "...", "seq_budget_min": 250, "distance_km": 2.1 }` | Emitted post-commit to matching online providers |
| `booking:status_changed` | Server -> Both | `{ "bo_id": 88, "bo_status": "arrived", "changed_by": 45, "timestamp": "..." }` | Emitted post-commit |
| `notification:new` | Server -> User | `{ "not_id": 300, "not_type": "provider_arrived", "not_title": "...", "not_body": "...", "not_data": {}, "not_created_at": "..." }` | Emitted post-commit |
| `call:initiate` | Client -> Server | `{ "bo_id": 88, "offer_sdp": "..." }` | Verifies active booking; emits `call:incoming` to peer |
| `call:incoming` | Server -> Peer | `{ "bo_id": 88, "caller_u_id": 101, "caller_name": "Youssef", "offer_sdp": "..." }` | Ephemeral |
| `call:accept` | Client -> Server | `{ "bo_id": 88, "answer_sdp": "..." }` | Relays `call:accepted` to caller |
| `call:reject` | Client -> Server | `{ "bo_id": 88, "reason": "busy" }` | Relays `call:rejected` to caller |
| `call:ice_candidate` | Client <-> Peer | `{ "bo_id": 88, "candidate": {} }` | Relays WebRTC ICE candidate |
| `call:end` | Client <-> Peer | `{ "bo_id": 88 }` | Relays `call:ended` |
| `error` | Server -> Client | `{ "code": "FORBIDDEN", "message": "Not a participant" }` | Standard error payload |
