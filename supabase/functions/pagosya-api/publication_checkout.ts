import { json, PagosyaError, isPlatformAdmin, requireOrgRole } from "../_shared/pagosya.ts";
import { startIntent } from "./helpers.ts";
import type { CheckoutDeps } from "./types.ts";

export async function createPublicationCheckout(deps: CheckoutDeps): Promise<Response> {
  const { req, admin, user, body, kind, sandbox, referenceId } = deps;

  if (kind === "event_publication" || kind === "class_publication") {
    // La publicación de clases está incluida en la suscripción mensual:
    // no se genera ningún cobro adicional.
    if (kind === "class_publication") {
      throw new PagosyaError("CLASS_PUBLICATION_INCLUDED", 409);
    }

    const isEvent = kind === "event_publication";
    const table = isEvent ? "events" : "dance_classes";
    const { data: entity } = await admin
      .from(table)
      .select("id, title, organization_id")
      .eq("id", referenceId)
      .maybeSingle();

    if (!entity) throw new PagosyaError("PUBLICATION_TARGET_NOT_FOUND", 404);

    // El admin de plataforma define el monto; la organización paga el
    // precio configurado en `payment_platform_config`.
    let amount: number;
    if (await isPlatformAdmin(admin, user.id)) {
      amount = Number(body.amount);
      if (!Number.isFinite(amount) || amount <= 0) {
        throw new PagosyaError("AMOUNT_REQUIRED", 400);
      }
    } else {
      await requireOrgRole(admin, entity.organization_id, user.id, [
        "owner",
        "admin",
        "manager",
      ]);

      const { data: config } = await admin
        .from("payment_platform_config")
        .select("class_publication_price, event_publication_price")
        .eq("id", true)
        .maybeSingle();

      const configured = Number(
        isEvent
          ? config?.event_publication_price
          : config?.class_publication_price,
      );
      if (!Number.isFinite(configured) || configured <= 0) {
        throw new PagosyaError("PUBLICATION_PRICE_NOT_CONFIGURED", 409);
      }
      amount = configured;
    }

    // Regla obligatoria: sin suscripción mensual activa no se genera el QR
    // de publicación. Además se cobra la publicación aparte.
    const { data: hasMembership, error: membershipError } = await admin.rpc(
      "organization_has_active_monthly_membership",
      { p_organization_id: entity.organization_id },
    );
    if (membershipError) throw new PagosyaError("MEMBERSHIP_CHECK_FAILED", 500);
    if (!hasMembership) {
      throw new PagosyaError("MEMBERSHIP_REQUIRED", 409);
    }

    const { data: alreadyPaid } = await admin
      .from(isEvent ? "event_publication_payments" : "dance_class_publication_payments")
      .select("id")
      .eq(isEvent ? "event_id" : "dance_class_id", referenceId)
      .maybeSingle();

    if (alreadyPaid) throw new PagosyaError("PUBLICATION_ALREADY_PAID", 409);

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

    return json(
      req,
      await startIntent(admin, {
        userId: user.id,
        organizationId: entity.organization_id,
        kind,
        referenceId,
        amount,
        currency: "BOB",
        affiliateId,
        metadata: { title: entity.title },
      }),
    );
  }
}
