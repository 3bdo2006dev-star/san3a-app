import fs from 'fs/promises';
import path from 'path';
import multer from 'multer';
import { v4 as uuidv4 } from 'uuid';
import { env } from '../../config/env';
import { Errors } from '../../utils/errors';

export interface SavedFile {
  fileKey: string;
  url: string;
  mimeType: string;
  size: number;
}

export interface StorageProvider {
  save(folder: string, ownerSegment: string | number, buffer: Buffer, mimeType: string): Promise<SavedFile>;
  read(fileKey: string): Promise<{ buffer: Buffer; mimeType: string }>;
  remove(fileKey: string): Promise<void>;
}

const MIME_TO_EXT: Record<string, string> = {
  'image/jpeg': 'jpg',
  'image/png': 'png',
  'image/webp': 'webp',
  'application/pdf': 'pdf',
};

const EXT_TO_MIME: Record<string, string> = {
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.png': 'image/png',
  '.webp': 'image/webp',
  '.pdf': 'application/pdf',
};

export function validateFileSignature(buffer: Buffer, declaredMime: string): string {
  if (!MIME_TO_EXT[declaredMime]) {
    throw Errors.unprocessable('UNSUPPORTED_FILE_TYPE', 'Supported formats: JPG, PNG, WebP, PDF');
  }
  if (buffer.length < 4) {
    throw Errors.unprocessable('INVALID_FILE', 'Uploaded file is empty or corrupted');
  }
  const isJpeg = buffer[0] === 0xff && buffer[1] === 0xd8 && buffer[2] === 0xff;
  const isPng = buffer[0] === 0x89 && buffer[1] === 0x50 && buffer[2] === 0x4e && buffer[3] === 0x47;
  const isWebp =
    buffer.length >= 12 &&
    buffer.subarray(0, 4).toString('ascii') === 'RIFF' &&
    buffer.subarray(8, 12).toString('ascii') === 'WEBP';
  const isPdf = buffer.subarray(0, 4).toString('ascii') === '%PDF';

  if (
    (declaredMime === 'image/jpeg' && !isJpeg) ||
    (declaredMime === 'image/png' && !isPng) ||
    (declaredMime === 'image/webp' && !isWebp) ||
    (declaredMime === 'application/pdf' && !isPdf)
  ) {
    throw Errors.unprocessable('INVALID_FILE_SIGNATURE', 'File content does not match declared MIME type');
  }
  return MIME_TO_EXT[declaredMime];
}

export class LocalStorageProvider implements StorageProvider {
  private baseDir: string;

  constructor(baseDir = env.STORAGE_LOCAL_DIR) {
    this.baseDir = path.resolve(baseDir);
  }

  async save(folder: string, ownerSegment: string | number, buffer: Buffer, mimeType: string): Promise<SavedFile> {
    const ext = validateFileSignature(buffer, mimeType);
    const safeFolder = folder.replace(/[^a-zA-Z0-9_-]/g, '');
    const safeOwner = String(ownerSegment).replace(/[^a-zA-Z0-9_-]/g, '');
    const fileName = `${uuidv4()}.${ext}`;
    const fileKey = `${safeFolder}/${safeOwner}/${fileName}`;
    const fullPath = path.resolve(this.baseDir, fileKey);

    if (!fullPath.startsWith(this.baseDir)) {
      throw Errors.badRequest('INVALID_PATH', 'Invalid storage path');
    }
    await fs.mkdir(path.dirname(fullPath), { recursive: true });
    await fs.writeFile(fullPath, buffer);

    return {
      fileKey,
      url: `/api/v1/files/${fileKey}`,
      mimeType,
      size: buffer.length,
    };
  }

  async read(fileKey: string): Promise<{ buffer: Buffer; mimeType: string }> {
    const normalized = path.normalize(fileKey).replace(/^(\.\.(\/|\\|$))+/, '');
    const fullPath = path.resolve(this.baseDir, normalized);
    if (!fullPath.startsWith(this.baseDir)) {
      throw Errors.forbidden('FORBIDDEN', 'Invalid file path');
    }
    try {
      const buffer = await fs.readFile(fullPath);
      const ext = path.extname(fullPath).toLowerCase();
      return { buffer, mimeType: EXT_TO_MIME[ext] ?? 'application/octet-stream' };
    } catch {
      throw Errors.notFound('FILE_NOT_FOUND', 'Requested file does not exist');
    }
  }

  async remove(fileKey: string): Promise<void> {
    const fullPath = path.resolve(this.baseDir, fileKey);
    if (fullPath.startsWith(this.baseDir)) {
      await fs.rm(fullPath, { force: true });
    }
  }
}

export const storageProvider: StorageProvider = new LocalStorageProvider();

export const uploadMiddleware = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: env.MAX_UPLOAD_SIZE_BYTES },
});
