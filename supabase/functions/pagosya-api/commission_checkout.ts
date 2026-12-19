import { json, PagosyaError, isPlatformAdmin, requireOrgRole } from "../_shared/pagosya.ts";
import { startIntent } from "./helpers.ts";
import type { CheckoutDeps } from "./types.ts";

export async function createCommissionCheckout(deps: CheckoutDeps): Promise<Response> {
  const { req, admin, user, kind, sandbox, referenceId } = deps;

  if (kind === "platform_commission") {
    const { data: invoice } = await admin
      .from("platform_commission_invoices")
      .select("id, organization_id, amount, currency, status")
      .eq("id", referenceId)
      .maybeSingle();

    if (!invoice) throw new PagosyaError("COMMISSION_NOT_FOUND", 404);
    if (!["pending", "overdue"].includes(String(invoice.status))) {
      throw new PagosyaError("COMMISSION_ALREADY_PAID", 409);
    }

    // La factura la puede pagar el admin de plataforma o la propia
    // academia (owner/admin). Ambos generan el mismo QR.
    if (!(await isPlatformAdmin(admin, user.id))) {
      await requireOrgRole(admin, invoice.organization_id, user.id);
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

    return json(
      req,
      await startIntent(admin, {
        userId: user.id,
        organizationId: invoice.organization_id,
        kind,
        referenceId: invoice.id,
        amount: Number(invoice.amount),
        currency: invoice.currency,
        affiliateId,
        metadata: { commission_invoice_id: invoice.id },
      }),
    );
  }
}
