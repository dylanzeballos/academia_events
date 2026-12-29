import { json, PagosyaError } from "../_shared/pagosya.ts";
import { affiliateFor, startIntent } from "./helpers.ts";
import type { CheckoutDeps } from "./types.ts";

export async function createClassPassCheckout(deps: CheckoutDeps): Promise<Response> {
  const { req, admin, user, body, kind, sandbox, referenceId } = deps;

  if (kind === "class_pass") {
    const sessionIds = (body.session_ids ?? []).filter(Boolean);
    if (!sessionIds.length) {
      throw new PagosyaError("SESSION_IDS_REQUIRED", 400);
    }

    const { data: quote, error } = await admin.rpc("quote_class_sessions", {
      p_enrollment_id: referenceId,
      p_session_ids: sessionIds,
      p_user_id: user.id,
    });
    if (error) throw new PagosyaError("QUOTE_FAILED", 500);
    if (!quote?.success) {
      throw new PagosyaError(quote?.reason ?? "CLASS_PASS_NOT_AVAILABLE", 409);
    }

    const affiliateId = sandbox
      ? "sandbox"
      : await affiliateFor(admin, quote.organization_id);

    const intent = await startIntent(admin, {
      userId: user.id,
      organizationId: quote.organization_id,
      kind,
      referenceId,
      amount: Number(quote.total_amount),
      currency: quote.currency,
      affiliateId,
      metadata: {
        mode: "sessions",
        session_ids: quote.session_ids,
        session_count: quote.session_count,
        price: quote.price,
      },
    });

    // Necesario para regenerar el QR con las mismas sesiones si vence.
    return json(req, { ...intent, session_ids: quote.session_ids });
  }
}

export async function createClassMonthlyCheckout(deps: CheckoutDeps): Promise<Response> {
  const { req, admin, user, kind, sandbox, referenceId } = deps;

  if (kind === "class_monthly") {
    const { data: quote, error } = await admin.rpc("quote_class_monthly", {
      p_enrollment_id: referenceId,
      p_user_id: user.id,
    });
    if (error) throw new PagosyaError("QUOTE_FAILED", 500);
    if (!quote?.success) {
      throw new PagosyaError(quote?.reason ?? "CLASS_MONTHLY_NOT_AVAILABLE", 409);
    }

    const affiliateId = sandbox
      ? "sandbox"
      : await affiliateFor(admin, quote.organization_id);

    return json(
      req,
      await startIntent(admin, {
        userId: user.id,
        organizationId: quote.organization_id,
        kind,
        referenceId,
        amount: Number(quote.total_amount),
        currency: quote.currency,
        affiliateId,
        metadata: {
          mode: "monthly",
          period_start: quote.period_start,
          period_end: quote.period_end,
          session_count: quote.session_count,
          price: quote.price,
        },
      }),
    );
  }
}

export async function createVipMembershipCheckout(deps: CheckoutDeps): Promise<Response> {
  const { req, admin, user, body, kind, sandbox, referenceId } = deps;

  if (kind === "vip_membership") {
    const organizationId = body.organization_id ?? referenceId;
    const { data: quote, error } = await admin.rpc("quote_vip_membership", {
      p_organization_id: organizationId,
      p_user_id: user.id,
    });
    if (error) throw new PagosyaError("QUOTE_FAILED", 500);
    if (!quote?.success) {
      throw new PagosyaError(quote?.reason ?? "VIP_NOT_AVAILABLE", 409);
    }

    const affiliateId = sandbox
      ? "sandbox"
      : await affiliateFor(admin, quote.organization_id);

    return json(
      req,
      await startIntent(admin, {
        userId: user.id,
        organizationId: quote.organization_id,
        kind,
        referenceId: quote.organization_id,
        amount: Number(quote.price ?? quote.price_monthly),
        currency: quote.currency,
        affiliateId,
        metadata: {
          mode: "vip",
          plan_id: quote.plan_id,
          sessions_count: quote.sessions_count,
          class_count: quote.class_count,
        },
      }),
    );
  }
}
