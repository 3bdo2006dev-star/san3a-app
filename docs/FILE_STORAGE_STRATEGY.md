# HIRAFY — File & Media Storage Strategy

## 1. Upload Use Cases Identified in Figma
1. **User Profile Avatar** (`users.u_profile_image`) — Public/authenticated profile photo.
2. **Provider Identity Verification** (`provider_documents.pd_doc_url`) — **Sensitive/Private**: National ID Front, National ID Back, Face Verification Selfie.
3. **Service Request Photos** (`service_request_media.sqm_media_url`) — Problem photos attached by customer.
4. **Chat Media** (`message.mes_media_url`) — Images/attachments shared in booking chat.
5. **Job Proof-of-Work & Spare Parts Receipts** (Object Storage under `bookings/{bo_id}/...`) — Captured during `Job In Progress`.
6. **Support Ticket Attachments** (Object Storage under `complaints/{com_id}/...`) — Uploaded via `Email Us`.

---

## 2. Storage Architecture
- **Abstraction (`StorageProvider` interface)**:
  - **Development / Local**: Structured local disk storage (`./storage/` outside public static root) served only through authorized API endpoints.
  - **Production**: S3-compatible object storage (AWS S3 / Cloudflare R2 / MinIO) using private buckets and short-lived pre-signed URLs.
- **Unique Naming**: `{domain}/{owner_or_entity_id}/{uuid_v4}.{ext}` (never trust original client filename).

---

## 3. Validation & Security Controls
- **Allowed MIME Types & Magic-Byte Verification**:
  - Images: `image/jpeg`, `image/png`, `image/webp` (verified via file header bytes, not just extension).
  - Documents (optional): `application/pdf`.
- **Size Limits**:
  - Profile/Chat/Request/Proof images: max **10 MB** (matches Figma `Supports: JPG, PNG (Max 10MB)`).
- **Access Control**:
  - **Never expose `provider_documents` via unrestricted public URLs.**
  - `GET /api/v1/files/:fileKey` (or signed URL endpoint) enforces JWT auth + ownership/role check (only the owning `sr_id` or an `admin` can retrieve `provider_documents`; only booking/conversation participants can retrieve chat/proof media).
