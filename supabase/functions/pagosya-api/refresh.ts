import { json, PagosyaError, isSandboxCheckoutId, pagosya } from "../_shared/pagosya.ts";
import { affiliateFor } from "./helpers.ts";
import type { Body } from "./types.ts";

export async function handleRefreshCheckout(
  req: Request,
  admin: any,
  user: any,
  body: Body,
): Promise<Response> {
  // intents (pase de clase / membresía)
  if (body.intent_id) {
    const { data: intent } = await admin
      .from("payment_intents")
      .select("id, user_id, kind, reference_id, amount, currency, affiliate_id, " +
        "status, pagosya_checkout_id")
      .eq("id", body.intent_id)
      .maybeSingle();

    if (!intent || intent.user_id !== user.id) {
      throw new PagosyaError("INTENT_NOT_FOUND", 404);
    }
    if (intent.status === "paid") {
      return json(req, { intent_id: intent.id, status: "paid", paid: true });
    }
    if (isSandboxCheckoutId(intent.pagosya_checkout_id)) {
      // El sandbox no confirma pagos ni envía webhooks: sigue pendiente.
      return json(req, {
        intent_id: intent.id,
        provider_status: "sandbox",
        status: intent.status,
        paid: false,
        sandbox: true,
      });
    }
    if (!intent.pagosya_checkout_id) {
      throw new PagosyaError("CHECKOUT_NOT_CREATED", 409);
    }

    const result = await pagosya("get_checkout_status", {
      affiliate_id: intent.affiliate_id,
      checkout_id: intent.pagosya_checkout_id,
    });
    const providerStatus = String(result.status ?? result.checkout?.status ?? "");

    if (providerStatus === "completed" || providerStatus === "paid") {
      await admin.rpc("pagosya_ingest_event", {
        p_event: {
          id: `reconcile:${intent.pagosya_checkout_id}`,
          event: "checkout.completed",
          affiliate_id: intent.affiliate_id,
          external_id: intent.reference_id,
          data: {
            checkout_id: intent.pagosya_checkout_id,
            payment_id: result.payment_id ?? result.id ?? null,
            amount: Number(intent.amount),
            currency: intent.currency,
          },
        },
      });
    }

    const { data: current } = await admin
      .from("payment_intents")
      .select("status")
      .eq("id", intent.id)
      .maybeSingle();

    return json(req, {
      intent_id: intent.id,
      provider_status: providerStatus || null,
      status: current?.status ?? intent.status,
      paid: current?.status === "paid",
    });
  }

  // órdenes de tickets
  if (!body.reference_id && !body.order_id) {
    throw new PagosyaError("REFERENCE_ID_REQUIRED", 400);
  }
  const orderId = body.reference_id ?? body.order_id!;

  const { data: order } = await admin
    .from("orders")
    .select(
      "id, user_id, status, total_amount, currency, order_number, " +
        "pagosya_checkout_id, events!inner(organization_id)",
    )
    .eq("id", orderId)
    .maybeSingle();

  if (!order || order.user_id !== user.id) {
    throw new PagosyaError("ORDER_NOT_FOUND", 404);
  }
  if (order.status === "paid" || order.status === "completed") {
    return json(req, { order_id: order.id, status: order.status, paid: true });
  }
  if (isSandboxCheckoutId(order.pagosya_checkout_id)) {
    // El sandbox no confirma pagos ni envía webhooks: sigue pendiente.
    return json(req, {
      order_id: order.id,
      provider_status: "sandbox",
      status: order.status,
      paid: false,
      sandbox: true,
    });
  }
  if (!order.pagosya_checkout_id) {
    throw new PagosyaError("CHECKOUT_NOT_CREATED", 409);
  }

  const organizationId = (order as any).events.organization_id as string;
  const affiliateId = await affiliateFor(admin, organizationId);

  const result = await pagosya("get_checkout_status", {
    affiliate_id: affiliateId,
    checkout_id: order.pagosya_checkout_id,
  });
  const providerStatus = String(result.status ?? result.checkout?.status ?? "");

  if (providerStatus === "completed" || providerStatus === "paid") {
    await admin.rpc("pagosya_ingest_event", {
      p_event: {
        id: `reconcile:${order.pagosya_checkout_id}`,
        event: "checkout.completed",
        affiliate_id: affiliateId,
        external_id: order.id,
        data: {
          checkout_id: order.pagosya_checkout_id,
          payment_id: result.payment_id ?? result.id ?? null,
          amount: Number(order.total_amount),
          currency: order.currency,
        },
      },
    });
  }

  const { data: current } = await admin
    .from("orders")
    .select("status")
    .eq("id", order.id)
    .maybeSingle();

  return json(req, {
    order_id: order.id,
    provider_status: providerStatus || null,
    status: current?.status ?? order.status,
    paid: current?.status === "paid" || current?.status === "completed",
  });
}
