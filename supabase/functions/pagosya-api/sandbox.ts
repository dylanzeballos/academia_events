import { json, PagosyaError, isPlatformAdmin, isSandboxCheckoutId, sandboxMode } from "../_shared/pagosya.ts";
import type { Body } from "./types.ts";

export async function handleSandboxConfirm(
  req: Request,
  admin: any,
  user: any,
  body: Body,
): Promise<Response> {
  if (!sandboxMode()) throw new PagosyaError("SANDBOX_DISABLED", 403);
  if (!body.order_id && !body.intent_id) {
    throw new PagosyaError("REFERENCE_ID_REQUIRED", 400);
  }

  const platformAdmin = await isPlatformAdmin(admin, user.id);

  let checkoutId: string;
  let amount: number;
  let currency: string;
  let reference: Record<string, string>;

  if (body.intent_id) {
    const { data: intent } = await admin
      .from("payment_intents")
      .select(
        "id, user_id, kind, reference_id, amount, currency, status, pagosya_checkout_id",
      )
      .eq("id", body.intent_id)
      .maybeSingle();

    if (!intent) throw new PagosyaError("INTENT_NOT_FOUND", 404);
    if (intent.user_id !== user.id && !platformAdmin) {
      throw new PagosyaError("FORBIDDEN", 403);
    }
    if (!isSandboxCheckoutId(intent.pagosya_checkout_id)) {
      throw new PagosyaError("NOT_A_SANDBOX_CHECKOUT", 409);
    }
    if (intent.status === "paid") {
      return json(req, {
        intent_id: intent.id,
        status: "paid",
        paid: true,
        sandbox: true,
        already_paid: true,
      });
    }
    if (intent.status !== "pending") {
      throw new PagosyaError("INTENT_NOT_PENDING", 409);
    }

    checkoutId = String(intent.pagosya_checkout_id);
    amount = Number(intent.amount);
    currency = intent.currency;
    reference = { intent_id: intent.id, reference_id: intent.reference_id };
  } else {
    const { data: order } = await admin
      .from("orders")
      .select("id, user_id, status, total_amount, currency, pagosya_checkout_id")
      .eq("id", body.order_id!)
      .maybeSingle();

    if (!order) throw new PagosyaError("ORDER_NOT_FOUND", 404);
    if (order.user_id !== user.id && !platformAdmin) {
      throw new PagosyaError("FORBIDDEN", 403);
    }
    if (!isSandboxCheckoutId(order.pagosya_checkout_id)) {
      throw new PagosyaError("NOT_A_SANDBOX_CHECKOUT", 409);
    }
    if (order.status === "paid" || order.status === "completed") {
      return json(req, {
        order_id: order.id,
        status: order.status,
        paid: true,
        sandbox: true,
        already_paid: true,
      });
    }
    if (order.status !== "pending") {
      throw new PagosyaError("ORDER_NOT_PENDING", 409);
    }

    checkoutId = String(order.pagosya_checkout_id);
    amount = Number(order.total_amount);
    currency = order.currency;
    reference = { order_id: order.id };
  }

  // Sin affiliate_id: en sandbox no existe la fila de comercio y la
  // validación de afiliado se omite cuando el campo es null.
  const { data: applied, error } = await admin.rpc("pagosya_ingest_event", {
    p_event: {
      id: `sandbox-confirm:${checkoutId}`,
      event: "checkout.completed",
      external_id: reference.order_id ?? reference.reference_id,
      data: {
        checkout_id: checkoutId,
        payment_id: `sandbox-pay-${checkoutId.replace(/^sandbox:/, "")}`,
        amount,
        currency,
      },
    },
  });

  if (error) throw new PagosyaError("SANDBOX_CONFIRM_FAILED", 500);
  if (applied && applied.ok === false) {
    throw new PagosyaError("SANDBOX_CONFIRM_REJECTED", 409);
  }

  return json(req, {
    ...reference,
    status: "paid",
    paid: true,
    sandbox: true,
    applied: applied ?? null,
  });
}
