// Tipos compartidos de pagosya-api.

export type Body = {
  action?: string;
  kind?:
    | "ticket"
    | "class_pass"
    | "class_monthly"
    | "vip_membership"
    | "membership"
    | "event_publication"
    | "class_publication";
  reference_id?: string;
  order_id?: string;
  organization_id?: string;
  email?: string;
  seat_ids?: string[];
  session_ids?: string[];
  intent_id?: string;
  amount?: number;
  offset?: number;
  url?: string;
  enabled?: boolean;
  rotate?: boolean;
  event_id?: string;
  branding_mode?: "powered_by_pagosya" | "white_label";
  payment_ui?: "merchant" | "provider" | "both";
};

export type CheckoutKind =
  | NonNullable<Body["kind"]>
  | "platform_commission";

export type CheckoutDeps = {
  req: Request;
  admin: any;
  user: any;
  body: Body;
  kind: CheckoutKind;
  sandbox: boolean;
  referenceId: string;
};
