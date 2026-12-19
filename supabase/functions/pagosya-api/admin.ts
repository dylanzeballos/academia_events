import { json, PagosyaError, pagosya, requirePlatformAdmin } from "../_shared/pagosya.ts";
import type { Body } from "./types.ts";

export async function handleAdminAction(
  req: Request,
  admin: any,
  user: any,
  body: Body,
): Promise<Response | null> {
  const action = body.action;

  if (action === "overview") {
    await requirePlatformAdmin(admin, user.id);
    return json(req, await pagosya("overview", { offset: body.offset ?? 0 }));
  }

  if (action === "webhook_get") {
    await requirePlatformAdmin(admin, user.id);
    return json(req, await pagosya("webhook_get", {}));
  }

  if (action === "webhook_set") {
    await requirePlatformAdmin(admin, user.id);
    if (!body.url) throw new PagosyaError("WEBHOOK_URL_REQUIRED", 400);

    let webhookUrl: URL;
    try {
      webhookUrl = new URL(body.url);
    } catch {
      throw new PagosyaError("INVALID_WEBHOOK_URL", 400);
    }
    if (webhookUrl.protocol !== "https:" || webhookUrl.search) {
      throw new PagosyaError("INVALID_WEBHOOK_URL", 400);
    }

    return json(
      req,
      await pagosya("webhook_set", {
        url: webhookUrl.toString(),
        enabled: body.enabled ?? true,
        rotate: body.rotate ?? false,
      }),
    );
  }

  if (action === "webhook_retry") {
    await requirePlatformAdmin(admin, user.id);
    if (!body.event_id) throw new PagosyaError("EVENT_ID_REQUIRED", 400);
    return json(req, await pagosya("webhook_retry", { event_id: body.event_id }));
  }

  return null;
}
