import crypto from 'crypto';
import { env } from '../../config/env';

export interface PaymentInitiationResult {
  transactionReference: string;
  checkoutUrl: string;
}

export interface PaymentGateway {
  initiateCardPayment(params: {
    bookingId: number;
    amount: number;
    currency: string;
    transactionReference: string;
  }): Promise<PaymentInitiationResult>;

  verifyWebhookSignature(rawBody: string, signatureHeader?: string): boolean;
}

export class SandboxPaymentGateway implements PaymentGateway {
  async initiateCardPayment(params: {
    bookingId: number;
    amount: number;
    currency: string;
    transactionReference: string;
  }): Promise<PaymentInitiationResult> {
    return {
      transactionReference: params.transactionReference,
      checkoutUrl: `https://sandbox.payments.hirafy.local/checkout/${params.transactionReference}`,
    };
  }

  verifyWebhookSignature(rawBody: string, signatureHeader?: string): boolean {
    if (!signatureHeader) return false;
    const expected = crypto
      .createHmac('sha256', env.PAYMENT_WEBHOOK_SECRET)
      .update(rawBody)
      .digest('hex');
    const sigBuf = Buffer.from(signatureHeader);
    const expBuf = Buffer.from(expected);
    if (sigBuf.length !== expBuf.length) return false;
    return crypto.timingSafeEqual(sigBuf, expBuf);
  }
}

export const paymentGateway: PaymentGateway = new SandboxPaymentGateway();
