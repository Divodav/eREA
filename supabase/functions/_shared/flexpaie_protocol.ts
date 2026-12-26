// Règles de l'API FlexPaie v2.0, sans réseau ni Supabase : testées par
// `deno test supabase/functions/_shared/`.

export const PAYMENT_URL =
  "https://corporateapi.flexpay.cd/api/rest/v1/paymentService";
export const CHECK_URL = "https://apicheck.flexpaie.com/api/rest/v1/check/";

type Json = Record<string, unknown>;
const isObject = (value: unknown): value is Json =>
  typeof value === "object" && value !== null && !Array.isArray(value);

/** Message fournisseur affichable : court, sans numéro de téléphone. */
export function providerMessage(value: unknown): string {
  if (typeof value !== "string") return "";
  return value.replace(/\d{9,}/g, "•••").replace(/\s+/g, " ").trim()
    .slice(0, 200);
}

export function mobileMoneyBody(input: {
  merchant: string;
  reference: string;
  phone: string;
  amount: number | string;
  currency: string;
  callbackUrl: string;
}) {
  return {
    merchant: input.merchant,
    type: "1",
    reference: input.reference,
    phone: input.phone,
    amount: String(input.amount),
    currency: input.currency,
    callback_url: input.callbackUrl,
  };
}

export type PaymentOutcome = {
  status: "pending" | "failed" | "unknown";
  orderNumber: string | null;
  message: string;
};

/**
 * Lit la réponse à une demande de paiement.
 * « failed » : FlexPaie a refusé la demande, aucun débit n'a été lancé.
 * « unknown » : le débit reste possible, il ne faut pas relancer à l'aveugle.
 */
export function readPaymentResponse(
  httpStatus: number,
  body: unknown,
): PaymentOutcome {
  const data = isObject(body) ? body : {};
  const code = String(data.code ?? "");
  const ok = httpStatus >= 200 && httpStatus < 300;
  const orderNumber =
    typeof data.orderNumber === "string" || typeof data.orderNumber === "number"
      ? String(data.orderNumber).trim()
      : "";

  if (ok && code === "0" && orderNumber) {
    return {
      status: "pending",
      orderNumber,
      message: "Confirmez sur votre téléphone.",
    };
  }
  if (code === "1") {
    return {
      status: "failed",
      orderNumber: null,
      message: providerMessage(data.message) || "Paiement refusé",
    };
  }
  // Jeton, marchand ou format refusé : la demande n'a pas été prise en compte.
  if ([400, 401, 403, 404, 405, 415, 422].includes(httpStatus)) {
    return {
      status: "failed",
      orderNumber: null,
      message:
        "Le service de paiement a refusé la demande. Aucun paiement n’a été lancé.",
    };
  }
  return {
    status: "unknown",
    orderNumber: orderNumber || null,
    message:
      "Réponse FlexPay à confirmer. Vérifiez votre solde Mobile Money avant de relancer, car un deuxième débit est possible.",
  };
}

/** 0 réussi ; 1 échoué ; 2 en attente ; 3 et 4 remboursé ; 5 annulé. */
export function transactionStatus(
  value: unknown,
): "success" | "failed" | "pending" {
  const status = String(value ?? "");
  if (status === "0") return "success";
  if (["1", "3", "4", "5"].includes(status)) return "failed";
  return "pending";
}

/**
 * Premier champ qui contredit la recharge, ou null si tout concorde.
 * Constaté en production : `check` renvoie sans `orderNumber`, et met dans
 * `reference` son propre numéro au lieu du nôtre. Ce numéro ne suffit que si
 * FlexPaie nous l'a donné en réponse à notre demande (`orderNumberTrusted`) ;
 * venu d'un callback non signé, il pourrait désigner le paiement d'un autre.
 */
export function transactionMismatch(
  tx: Json,
  expected: {
    reference: string;
    amount: number | string;
    currency: string;
    orderNumber: string;
    orderNumberTrusted: boolean;
  },
): string | null {
  if (
    tx.reference !== expected.reference &&
    !(expected.orderNumberTrusted && tx.reference === expected.orderNumber)
  ) return "reference";
  if (
    tx.orderNumber != null && tx.orderNumber !== "" &&
    String(tx.orderNumber) !== expected.orderNumber
  ) return "orderNumber";
  if (
    tx.amount == null || tx.amount === "" ||
    Number(tx.amount) !== Number(expected.amount)
  ) return "amount";
  if (tx.currency !== expected.currency) return "currency";
  return null;
}

/**
 * Jeton copié depuis un mail : préfixe « Bearer », guillemets et retours à la
 * ligne en trop. Un jeton JWT ne contient jamais d'espace.
 */
export function cleanToken(value: string | undefined): string {
  return (value ?? "").replace(/[\s\u200b-\u200d\ufeff"'«»]/g, "")
    .replace(/^Bearer:?/i, "");
}

/** Forme du jeton, sans sa valeur : de quoi repérer une copie incomplète. */
export function tokenShape(token: string) {
  const parts = token.split(".");
  let claims: Json | null = null;
  try {
    const body = (parts[1] ?? "").replace(/-/g, "+").replace(/_/g, "/");
    const parsed = JSON.parse(atob(body));
    if (isObject(parsed)) claims = parsed;
  } catch { /* jeton illisible */ }
  return {
    length: token.length,
    parts: parts.map((part) => part.length),
    readable: claims !== null,
    expires: typeof claims?.exp === "number"
      ? new Date(claims.exp * 1000).toISOString().slice(0, 10)
      : null,
  };
}
