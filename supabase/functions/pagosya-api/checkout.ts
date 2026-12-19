import { PagosyaError, sandboxMode } from "../_shared/pagosya.ts";
import type { Body, CheckoutDeps } from "./types.ts";
import { createClassMonthlyCheckout, createClassPassCheckout, createVipMembershipCheckout } from "./class_checkout.ts";
import { createCommissionCheckout } from "./commission_checkout.ts";
import { createMembershipCheckout } from "./membership_checkout.ts";
import { createPublicationCheckout } from "./publication_checkout.ts";
import { createTicketCheckout } from "./ticket_checkout.ts";

export async function handleCreateCheckout(
  req: Request,
  admin: any,
  user: any,
  body: Body,
): Promise<Response> {
  const kind = body.kind ?? "ticket";
  const sandbox = sandboxMode();
  const referenceId = body.reference_id ?? body.order_id;
  if (!referenceId) throw new PagosyaError("REFERENCE_ID_REQUIRED", 400);

  const deps: CheckoutDeps = { req, admin, user, body, kind, sandbox, referenceId };
  if (kind === "ticket") return createTicketCheckout(deps);
  if (kind === "class_pass") return createClassPassCheckout(deps);
  if (kind === "class_monthly") return createClassMonthlyCheckout(deps);
  if (kind === "vip_membership") return createVipMembershipCheckout(deps);
  if (kind === "membership") return createMembershipCheckout(deps);
  if (kind === "event_publication" || kind === "class_publication") {
    return createPublicationCheckout(deps);
  }
  if ((kind as string) === "platform_commission") {
    return createCommissionCheckout(deps);
  }
  throw new PagosyaError("UNKNOWN_KIND", 400);
}
