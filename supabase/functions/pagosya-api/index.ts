// pagosya-api
// Endpoint autenticado (JWT del usuario) para operar PagosYa desde el backend.
// La clave de plataforma (spk_) nunca sale de esta función.
import { adminClient, errorResponse, json, PagosyaError, requireUser } from "../_shared/pagosya.ts";
import { handleAdminAction } from "./admin.ts";
import { handleCreateCheckout } from "./checkout.ts";
import { handleMerchantAction } from "./merchant.ts";
import { handleRefreshCheckout } from "./refresh.ts";
import { handleSandboxConfirm } from "./sandbox.ts";
import type { Body } from "./types.ts";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return json(req, { ok: true });
  if (req.method !== "POST") return json(req, { error: "METHOD_NOT_ALLOWED" }, 405);

  const admin = adminClient();

  try {
    const user = await requireUser(req, admin);
    const body = (await req.json().catch(() => ({}))) as Body;
    const action = body.action;

    if (action === "create_checkout") {
      return await handleCreateCheckout(req, admin, user, body);
    }
    if (action === "refresh_checkout") {
      return await handleRefreshCheckout(req, admin, user, body);
    }
    if (action === "sandbox_confirm") {
      return await handleSandboxConfirm(req, admin, user, body);
    }

    const merchantResponse = await handleMerchantAction(req, admin, user, body);
    if (merchantResponse) return merchantResponse;

    const adminResponse = await handleAdminAction(req, admin, user, body);
    if (adminResponse) return adminResponse;

    throw new PagosyaError("UNKNOWN_ACTION", 400);
  } catch (err) {
    return errorResponse(req, err);
  }
});
