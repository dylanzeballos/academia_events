import { json, PagosyaError, requireOrgRole } from "../_shared/pagosya.ts";
import { startIntent } from "./helpers.ts";
import type { CheckoutDeps } from "./types.ts";

export async function createMembershipCheckout(deps: CheckoutDeps): Promise<Response> {
  const { req, admin, user, kind, sandbox, referenceId } = deps;

  if (kind === "membership") {
    const { data: subscription } = await admin
      .from("subscriptions")
      .select(
        "id, organization_id, plan_id, status, billing_interval, " +
          "subscription_plans!inner(price, currency, name)",
      )
      .eq("id", referenceId)
      .maybeSingle();

    if (!subscription) throw new PagosyaError("SUBSCRIPTION_NOT_FOUND", 404);
    await requireOrgRole(admin, subscription.organization_id, user.id);

    if (!["pending", "past_due"].includes(String(subscription.status))) {
      throw new PagosyaError("SUBSCRIPTION_NOT_PAYABLE", 409);
    }

    let affiliateId = "sandbox";
    if (!sandbox) {
      const { data: config } = await admin
        .from("payment_platform_config")
        .select("affiliate_id")
        .eq("id", true)
        .maybeSingle();

      if (!config?.affiliate_id) {
        throw new PagosyaError("PLATFORM_MERCHANT_NOT_CONFIGURED", 409);
      }
      affiliateId = config.affiliate_id;
    }

    const plan = (subscription as any).subscription_plans;

    return json(
      req,
      await startIntent(admin, {
        userId: user.id,
        organizationId: subscription.organization_id,
        kind,
        referenceId,
        amount: Number(plan.price),
        currency: plan.currency,
        affiliateId,
        metadata: { plan: plan.name, billing_interval: subscription.billing_interval },
      }),
    );
  }
}
