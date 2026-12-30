import { json, PagosyaError, pagosya, requireOrgRole, requirePlatformAdmin } from "../_shared/pagosya.ts";
import { BANK_URL, affiliateFor, createMerchant } from "./helpers.ts";
import type { Body } from "./types.ts";

export async function handleMerchantAction(
  req: Request,
  admin: any,
  user: any,
  body: Body,
): Promise<Response | null> {
  const action = body.action;
  if (action === "merchant_create") {
    if (!body.organization_id) {
      throw new PagosyaError("ORGANIZATION_ID_REQUIRED", 400);
    }
    await requireOrgRole(admin, body.organization_id, user.id);

    const { data: org } = await admin
      .from("organizations")
      .select("id, name, email, phone_number")
      .eq("id", body.organization_id)
      .maybeSingle();
    if (!org) throw new PagosyaError("ORGANIZATION_NOT_FOUND", 404);

    const { data: existing } = await admin
      .from("organization_payment_accounts")
      .select("affiliate_id, branding_mode, payment_ui, bank_status")
      .eq("organization_id", org.id)
      .maybeSingle();

    if (existing) {
      return json(req, { organization_id: org.id, ...existing, reused: true });
    }

    // El correo del comercio queda fijo en PagosYa (no se puede editar desde
    // la página de banco), así que se toma el que confirma la app o, si no
    // viene, el de la academia / el usuario que activa.
    const email = (body.email ?? "").trim() || (org.email ?? user.email ?? "");
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
      throw new PagosyaError("INVALID_EMAIL", 400);
    }

    // Se guarda antes de llamar a PagosYa: si la afiliación queda a medias o
    // falla, el reintento propone el mismo correo y los datos son compatibles.
    if (email !== org.email) {
      await admin.from("organizations").update({ email }).eq("id", org.id);
    }

    const affiliateId = await createMerchant(admin, {
      externalId: org.id,
      displayName: org.name,
      email,
      brandingMode: body.branding_mode ?? "powered_by_pagosya",
      paymentUi: body.payment_ui ?? "both",
    });

    const { error } = await admin.from("organization_payment_accounts").insert({
      organization_id: org.id,
      affiliate_id: affiliateId,
      external_id: org.id,
      branding_mode: body.branding_mode ?? "powered_by_pagosya",
      payment_ui: body.payment_ui ?? "both",
    });
    if (error) throw new PagosyaError("MERCHANT_SAVE_FAILED", 500);

    return json(req, {
      organization_id: org.id,
      affiliate_id: affiliateId,
      bank_status: null,
    });
  }

  // Comercio de la propia plataforma (para membresías).
  if (action === "platform_merchant_create") {
    await requirePlatformAdmin(admin, user.id);

    const { data: config } = await admin
      .from("payment_platform_config")
      .select("affiliate_id, branding_mode")
      .eq("id", true)
      .maybeSingle();
    if (config?.affiliate_id) {
      return json(req, {
        affiliate_id: config.affiliate_id,
        branding_mode: config.branding_mode ?? "powered_by_pagosya",
        reused: true,
      });
    }

    const affiliateId = await createMerchant(admin, {
      externalId: "platform",
      displayName: "Beat Dance",
      email: user.email ?? undefined,
      brandingMode: config?.branding_mode ?? "white_label",
      paymentUi: "both",
    });

    const { error } = await admin
      .from("payment_platform_config")
      .upsert({
        id: true,
        affiliate_id: affiliateId,
        external_id: "platform",
        branding_mode: config?.branding_mode ?? "white_label",
      });
    if (error) throw new PagosyaError("PLATFORM_MERCHANT_SAVE_FAILED", 500);

    return json(req, {
      affiliate_id: affiliateId,
      branding_mode: config?.branding_mode ?? "white_label",
    });
  }

  // Banco del comercio de la plataforma (membresías y publicaciones).
  if (action === "platform_merchant_summary") {
    await requirePlatformAdmin(admin, user.id);

    const { data: config } = await admin
      .from("payment_platform_config")
      .select("affiliate_id")
      .eq("id", true)
      .maybeSingle();
    if (!config?.affiliate_id) {
      throw new PagosyaError("PLATFORM_MERCHANT_NOT_CONFIGURED", 409);
    }

    const summary = await pagosya("merchant_summary", {
      affiliate_id: config.affiliate_id,
    });
    return json(req, {
      affiliate_id: config.affiliate_id,
      bank_status: summary.bank?.status ?? summary.bank_status ?? null,
      summary,
    });
  }

  if (action === "platform_bank_session") {
    await requirePlatformAdmin(admin, user.id);

    const { data: config } = await admin
      .from("payment_platform_config")
      .select("affiliate_id")
      .eq("id", true)
      .maybeSingle();
    if (!config?.affiliate_id) {
      throw new PagosyaError("PLATFORM_MERCHANT_NOT_CONFIGURED", 409);
    }

    const session = await pagosya("create_session", {
      affiliate_id: config.affiliate_id,
      component: "bank",
      actor_ref: user.id,
    });

    if (!session.token) throw new PagosyaError("SESSION_WITHOUT_TOKEN", 502);

    return json(req, { url: `${BANK_URL}#${session.token}`, expires_in: 1800 });
  }

  if (action === "create_bank_session") {
    if (!body.organization_id) {
      throw new PagosyaError("ORGANIZATION_ID_REQUIRED", 400);
    }
    await requireOrgRole(admin, body.organization_id, user.id);

    const affiliateId = await affiliateFor(admin, body.organization_id);
    const session = await pagosya("create_session", {
      affiliate_id: affiliateId,
      component: "bank",
      actor_ref: user.id,
    });

    if (!session.token) throw new PagosyaError("SESSION_WITHOUT_TOKEN", 502);

    return json(req, { url: `${BANK_URL}#${session.token}`, expires_in: 1800 });
  }

  if (action === "create_commission_session") {
    if (!body.organization_id) {
      throw new PagosyaError("ORGANIZATION_ID_REQUIRED", 400);
    }
    await requireOrgRole(admin, body.organization_id, user.id);

    const affiliateId = await affiliateFor(admin, body.organization_id);
    const session = await pagosya("create_session", {
      affiliate_id: affiliateId,
      component: "commission",
      actor_ref: user.id,
    });

    if (!session.token) throw new PagosyaError("SESSION_WITHOUT_TOKEN", 502);

    return json(req, { url: `${BANK_URL}#${session.token}`, expires_in: 1800 });
  }

  // El admin de plataforma revisa la comisión de una academia concreta.
  if (action === "admin_commission_session") {
    await requirePlatformAdmin(admin, user.id);
    if (!body.organization_id) {
      throw new PagosyaError("ORGANIZATION_ID_REQUIRED", 400);
    }

    const { data: account } = await admin
      .from("organization_payment_accounts")
      .select("affiliate_id")
      .eq("organization_id", body.organization_id)
      .maybeSingle();

    if (!account?.affiliate_id) {
      throw new PagosyaError("ORGANIZATION_NOT_ONBOARDED", 409);
    }

    const session = await pagosya("create_session", {
      affiliate_id: account.affiliate_id,
      component: "commission",
      actor_ref: user.id,
    });

    if (!session.token) throw new PagosyaError("SESSION_WITHOUT_TOKEN", 502);

    return json(req, { url: `${BANK_URL}#${session.token}`, expires_in: 1800 });
  }

  // Comisión de PagosYa sobre la cuenta de la plataforma (membresías y
  // publicación de eventos). Solo admin.
  if (action === "platform_commission_session") {
    await requirePlatformAdmin(admin, user.id);

    const { data: config } = await admin
      .from("payment_platform_config")
      .select("affiliate_id")
      .eq("id", true)
      .maybeSingle();

    if (!config?.affiliate_id) {
      throw new PagosyaError("PLATFORM_MERCHANT_NOT_CONFIGURED", 409);
    }

    const session = await pagosya("create_session", {
      affiliate_id: config.affiliate_id,
      component: "commission",
      actor_ref: user.id,
    });

    if (!session.token) throw new PagosyaError("SESSION_WITHOUT_TOKEN", 502);

    return json(req, { url: `${BANK_URL}#${session.token}`, expires_in: 1800 });
  }

  if (action === "merchant_summary") {
    if (!body.organization_id) {
      throw new PagosyaError("ORGANIZATION_ID_REQUIRED", 400);
    }
    await requireOrgRole(admin, body.organization_id, user.id);

    const affiliateId = await affiliateFor(admin, body.organization_id);
    const summary = await pagosya("merchant_summary", { affiliate_id: affiliateId });

    const bankStatus = summary.bank?.status ?? summary.bank_status ?? null;
    if (bankStatus) {
      await admin
        .from("organization_payment_accounts")
        .update({ bank_status: bankStatus, bank_updated_at: new Date().toISOString() })
        .eq("organization_id", body.organization_id);
    }

    return json(req, summary);
  }

  return null;
}
