import { env } from '../../config/env';
import { logger } from '../../config/logger';

export interface PushPayload {
  userId: number;
  title: string;
  body: string;
  data?: Record<string, unknown>;
}

export interface PushNotificationService {
  sendToUser(payload: PushPayload): Promise<void>;
}

class LoggingPushService implements PushNotificationService {
  async sendToUser(payload: PushPayload): Promise<void> {
    if (env.FCM_ENABLED) {
      logger.info({ userId: payload.userId, title: payload.title }, 'FCM push dispatch');
    } else {
      logger.debug({ userId: payload.userId, title: payload.title }, 'Push notification (FCM disabled)');
    }
  }
}

export const pushNotificationService: PushNotificationService = new LoggingPushService();
