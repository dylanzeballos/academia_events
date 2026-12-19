import { json, PagosyaError, isSandboxCheckoutId, pagosya, sandboxCheckout } from "../_shared/pagosya.ts";
import { affiliateFor, appUrl, checkoutExpiry, checkoutUrls } from "./helpers.ts";
import type { CheckoutDeps } from "./types.ts";

export async function createTicketCheckout(deps: CheckoutDeps): Promise<Response> {
  const { req, admin, user, body, kind, sandbox, referenceId } = deps;

  if (kind === "ticket") {
    const { data: order } = await admin
      .from("orders")
      .select(
        "id, user_id, event_id, order_number, status, total_amount, currency, " +
          "pagosya_checkout_id, pagosya_checkout_url, pagosya_qr_data_url, " +
          "events!inner(organization_id, title)",
      )
      .eq("id", referenceId)
      .maybeSingle();

    if (!order || order.user_id !== user.id) {
      throw new PagosyaError("ORDER_NOT_FOUND", 404);
    }
    if (order.status !== "pending") {
      throw new PagosyaError(
        order.status === "paid" || order.status === "completed"
          ? "ORDER_ALREADY_PAID"
          : "ORDER_NOT_PENDING",
        409,
      );
    }

    const organizationId = (order as any).events.organization_id as string;

    if (order.pagosya_checkout_id) {
      return json(req, {
        kind,
        reference_id: order.id,
        order_id: order.id,
        checkout_id: order.pagosya_checkout_id,
        checkout_url: order.pagosya_checkout_url,
        qr_data_url: order.pagosya_qr_data_url,
        total_amount: order.total_amount,
        currency: order.currency,
        order_number: order.order_number,
        reused: true,
        sandbox: isSandboxCheckoutId(order.pagosya_checkout_id),
        expires_at: checkoutExpiry(),
      });
    }

    const affiliateId = sandbox ? "sandbox" : await affiliateFor(admin, organizationId);
    const { data: profile } = await admin
      .from("profiles")
      .select("first_name, last_name, phone_number")
      .eq("id", user.id)
      .maybeSingle();

    const checkoutPayload = {
      amount: Number(order.total_amount),
      currency: order.currency,
      order_id: order.id,
      expiration_minutes: 15,
      success_url: appUrl("/pago/confirmado"),
      cancel_url: appUrl("/pago/cancelado"),
      customer: {
        name: [profile?.first_name, profile?.last_name].filter(Boolean).join(" ") || "Cliente",
        email: user.email ?? undefined,
        phone: profile?.phone_number ?? undefined,
      },
    };

    const result = sandbox
      ? await sandboxCheckout(checkoutPayload)
      : await pagosya("create_checkout", {
          affiliate_id: affiliateId,
          checkout: checkoutPayload,
        });

    const urls = checkoutUrls(result);
    if (!urls.checkoutId) throw new PagosyaError("PAGOSYA_WITHOUT_CHECKOUT_ID", 502);

    await admin
      .from("orders")
      .update({
        pagosya_checkout_id: urls.checkoutId,
        pagosya_checkout_url: urls.checkoutUrl,
        pagosya_qr_data_url: urls.qrDataUrl,
        pagosya_seat_ids: body.seat_ids?.length ? body.seat_ids : null,
      })
      .eq("id", order.id);

    return json(req, {
      kind,
      reference_id: order.id,
      order_id: order.id,
      checkout_id: urls.checkoutId,
      checkout_url: urls.checkoutUrl,
      qr_data_url: urls.qrDataUrl,
      total_amount: order.total_amount,
      currency: order.currency,
      order_number: order.order_number,
      sandbox,
      expires_at: checkoutExpiry(urls.expiresAt),
    });
  }
}
