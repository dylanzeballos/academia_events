// Utilidades compartidas de pagosya-api.
import {
  pagosya,
  PagosyaError,
  sandboxCheckout,
  sandboxCheckoutId,
  sandboxMode,
} from "../_shared/pagosya.ts";

export const BANK_URL = "https://www.pagosya.com.bo/plataformas/componente";
export const CHECKOUT_TTL_MINUTES = 15;

/** Vencimiento del checkout: el del proveedor si viene; si no, 15 minutos. */
export function checkoutExpiry(iso?: string | null): string {
  return iso ?? new Date(Date.now() + CHECKOUT_TTL_MINUTES * 60_000).toISOString();
}

export function checkoutUrls(result: Record<string, any>) {
  const rawId =
    result.checkout_id ?? result.id ?? result.checkout?.checkout_id ?? null;
  const isSandbox =
    result.sandbox === true || result.environment === "sandbox";
  return {
    checkoutId: rawId
      ? (isSandbox ? sandboxCheckoutId(String(rawId)) : String(rawId))
      : null,
    checkoutUrl:
      result.checkout_url ?? result.url ?? result.checkout?.url ?? null,
    qrDataUrl:
      result.qr?.data_url ??
      result.qr_data_url ??
      result.qr_image ??
      result.checkout?.qr?.data_url ??
      null,
    expiresAt:
      result.expires_at ?? result.checkout?.expires_at ?? result.expiresAt ?? null,
  };
}

export function appUrl(path: string) {
  return `${Deno.env.get("APP_BASE_URL") ?? "https://app.academia.bo"}${path}`;
}

export async function affiliateFor(admin: any, organizationId: string): Promise<string> {
  const { data } = await admin
    .from("organization_payment_accounts")
    .select("affiliate_id, bank_status")
    .eq("organization_id", organizationId)
    .maybeSingle();

  if (!data) throw new PagosyaError("ORGANIZATION_NOT_ONBOARDED", 409);
  if (data.bank_status && data.bank_status !== "connected") {
    throw new PagosyaError("BANK_INTEGRATION_REQUIRED", 409);
  }
  return data.affiliate_id;
}

export async function createMerchant(
  _admin: any,
  params: {
    externalId: string;
    displayName: string;
    email?: string;
    brandingMode: string;
    paymentUi: string;
  },
): Promise<string> {
  const result = await pagosya("merchant_create", {
    external_id: params.externalId,
    display_name: params.displayName,
    email: params.email,
    branding_mode: params.brandingMode,
    payment_ui: params.paymentUi,
  });

  const affiliateId = result.id ?? result.commerce?.id ?? result.affiliate_id;
  if (!affiliateId) throw new PagosyaError("MERCHANT_WITHOUT_ID", 502);
  return String(affiliateId);
}

export async function startIntent(
  admin: any,
  params: {
    userId: string;
    organizationId: string;
    kind:
      | "class_pass"
      | "class_monthly"
      | "vip_membership"
      | "membership"
      | "event_publication"
      | "class_publication"
      | "platform_commission";
    referenceId: string;
    amount: number;
    currency: string;
    affiliateId: string;
    metadata: Record<string, unknown>;
  },
) {
  const { data: existing } = await admin
    .from("payment_intents")
    .select(
      "id, checkout_url, qr_data_url, pagosya_checkout_id, amount, currency, expires_at, metadata",
    )
    .eq("kind", params.kind)
    .eq("reference_id", params.referenceId)
    .eq("user_id", params.userId)
    .eq("status", "pending")
    .maybeSingle();

  const existingExpiresAt = existing?.expires_at
    ? Date.parse(existing.expires_at)
    : Number.NaN;
  const existingIsValid =
    Boolean(existing?.pagosya_checkout_id) &&
    Number.isFinite(existingExpiresAt) &&
    existingExpiresAt > Date.now();

  if (existingIsValid) {
    const incomingSessions = Array.isArray(params.metadata.session_ids)
      ? (params.metadata.session_ids as string[])
      : [];
    const existingSessions = Array.isArray((existing as any).metadata?.session_ids)
      ? ((existing as any).metadata.session_ids as string[])
      : [];

    const sameSessions =
      params.kind !== "class_pass" ||
      JSON.stringify([...existingSessions].sort()) ===
        JSON.stringify([...incomingSessions].sort());

    if (sameSessions) {
      return {
        kind: params.kind,
        reference_id: params.referenceId,
        intent_id: existing!.id,
        checkout_id: existing!.pagosya_checkout_id,
        checkout_url: existing!.checkout_url,
        qr_data_url: existing!.qr_data_url,
        total_amount: existing!.amount,
        currency: existing!.currency,
        reused: true,
        sandbox: isSandboxCheckoutId(existing!.pagosya_checkout_id),
        expires_at: checkoutExpiry(existing!.expires_at),
      };
    }
  }

  // Un cobro vencido (o con otras sesiones) ya no se puede reutilizar: se
  // cancela y se genera uno nuevo para que el QR no quede pegado en expirado.
  if (existing) {
    await admin
      .from("payment_intents")
      .update({
        status: "cancelled",
        pagosya_checkout_id: null,
        checkout_url: null,
        qr_data_url: null,
        updated_at: new Date().toISOString(),
      })
      .eq("id", existing.id);
  }

  const checkoutPayload = {
    amount: params.amount,
    currency: params.currency,
    // Las publicaciones y las comisiones reutilizan el id del objeto; PagosYa
    // necesita un order_id distinto por intento para no devolver el viejo.
    order_id: (params.kind === "event_publication" ||
        params.kind === "platform_commission")
      ? `${params.referenceId}-${Date.now()}`
      : params.referenceId,
    expiration_minutes: 15,
    success_url: appUrl("/pago/confirmado"),
    cancel_url: appUrl("/pago/cancelado"),
  };

  const sandbox = sandboxMode();
  const result = sandbox
    ? await sandboxCheckout(checkoutPayload)
    : await pagosya("create_checkout", {
        affiliate_id: params.affiliateId,
        checkout: checkoutPayload,
      });

  const urls = checkoutUrls(result);
  if (!urls.checkoutId) throw new PagosyaError("PAGOSYA_WITHOUT_CHECKOUT_ID", 502);

  const expiresAt = checkoutExpiry(urls.expiresAt);

  const { data: intent, error } = await admin
    .from("payment_intents")
    .insert({
      kind: params.kind,
      reference_id: params.referenceId,
      user_id: params.userId,
      organization_id: params.organizationId,
      amount: params.amount,
      currency: params.currency,
      affiliate_id: params.affiliateId,
      pagosya_checkout_id: urls.checkoutId,
      checkout_url: urls.checkoutUrl,
      qr_data_url: urls.qrDataUrl,
      metadata: params.metadata,
      expires_at: expiresAt,
    })
    .select("id")
    .single();

  if (error || !intent) throw new PagosyaError("INTENT_SAVE_FAILED", 500);

  return {
    kind: params.kind,
    reference_id: params.referenceId,
    intent_id: intent.id,
    checkout_id: urls.checkoutId,
    checkout_url: urls.checkoutUrl,
    qr_data_url: urls.qrDataUrl,
    total_amount: params.amount,
    currency: params.currency,
    sandbox,
    expires_at: expiresAt,
  };
}
