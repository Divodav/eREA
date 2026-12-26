import { admin, HttpError, rpc, send } from "./server.ts";
import {
  CHECK_URL,
  cleanToken,
  PAYMENT_URL,
  providerMessage,
  tokenShape,
  transactionMismatch,
  transactionStatus,
} from "./flexpaie_protocol.ts";

/** Échec de vérification ; `reason` est un code court, sans donnée privée. */
export class CheckError extends HttpError {
  constructor(status: number, message: string, public reason: string) {
    super(status, message);
  }
}
async function check(orderNumber: string, token: string) {
  const unavailable =
    "Le service externe ne répond pas. Nous vérifions votre demande.";
  let response: Response;
  try {
    response = await send(`${CHECK_URL}${encodeURIComponent(orderNumber)}`, {
      headers: { Authorization: `Bearer ${token}` },
    });
  } catch {
    throw new CheckError(502, unavailable, "network");
  }
  const body = await response.json().catch(() => null);
  if (!response.ok) {
    throw new CheckError(502, unavailable, `http_${response.status}`);
  }
  if (typeof body !== "object" || body === null) {
    throw new CheckError(502, unavailable, "invalid_response");
  }
  return body;
}
export function credentials() {
  const token = cleanToken(Deno.env.get("FLEXPAIE_BEARER_TOKEN"));
  const merchant = Deno.env.get("FLEXPAIE_MERCHANT_CODE")?.trim();
  if (!token || !merchant) {
    throw new HttpError(503, "Les recharges sont momentanément indisponibles.");
  }
  return { token, merchant };
}
/**
 * FlexPaie accepte-t-il notre jeton ? La demande est vide (ni marchand, ni
 * numéro, ni montant) : elle ne peut lancer aucun paiement. La valeur du jeton
 * n'est jamais rendue.
 */
export async function probeCredentials() {
  const { token } = credentials();
  const ask = async (headers: Record<string, string>) => {
    try {
      const response = await send(PAYMENT_URL, {
        method: "POST",
        headers: { "Content-Type": "application/json", ...headers },
        body: "{}",
      });
      const text = await response.text();
      return {
        http: response.status,
        type: response.headers.get("content-type"),
        text: providerMessage(
          text.replace(/<style[\s\S]*?<\/style>/gi, "").replace(/<[^>]*>/g, " ")
            .replaceAll(token, "•••"),
        ),
      };
    } catch (e) {
      return { http: 0, type: null, text: (e as Error).name };
    }
  };
  return {
    token: tokenShape(token),
    withToken: await ask({ Authorization: `Bearer ${token}` }),
    withoutToken: await ask({}),
  };
}
export async function reconcile(
  recharge: Record<string, any>,
  callback: Record<string, unknown> = {},
) {
  const { token } = credentials();
  const orderNumber = recharge.flexpaie_reference || callback.orderNumber;
  if (!orderNumber || !/^[a-zA-Z0-9_-]{3,200}$/.test(String(orderNumber))) {
    return {
      ...recharge,
      status: recharge.status === "pending" ? "unknown" : recharge.status,
      message:
        "La référence FlexPay manque encore. Ne relancez pas le paiement; contactez le support pour le rapprochement.",
    };
  }
  const result = await check(String(orderNumber), token);
  const tx = result.transaction;
  if (String(result.code) !== "0" || !tx) {
    return {
      status: recharge.status,
      message: "Nous vérifions votre paiement.",
    };
  }
  const mismatch = transactionMismatch(tx, {
    reference: recharge.reference,
    amount: recharge.amount,
    currency: recharge.currency,
    orderNumber: String(orderNumber),
    orderNumberTrusted: Boolean(recharge.flexpaie_reference),
  });
  if (mismatch) {
    // Numéros de téléphone masqués : FlexPaie en ajoute à ses identifiants.
    console.error("flexpaie_check_mismatch", {
      recharge: recharge.id,
      field: mismatch,
      expected: recharge.reference,
      received: providerMessage(String(tx.reference ?? "")),
      status: String(tx.status ?? ""),
      fields: Object.keys(tx).slice(0, 15),
    });
    throw new CheckError(
      409,
      "Les informations du paiement ne correspondent pas. Le support doit vérifier la transaction.",
      `mismatch_${mismatch}`,
    );
  }
  const status = transactionStatus(tx.status);
  const verifiedEvent = {
    reference: tx.reference,
    orderNumber: String(orderNumber),
    amount: Number(tx.amount),
    currency: tx.currency,
    status: String(tx.status),
  };
  const hash = new Uint8Array(
    await crypto.subtle.digest(
      "SHA-256",
      new TextEncoder().encode(JSON.stringify(verifiedEvent)),
    ),
  );
  const eventKey = Array.from(hash, (x) => x.toString(16).padStart(2, "0"))
    .join("");
  const safeCallback = {
    reference: typeof callback.reference === "string"
      ? callback.reference.slice(0, 64)
      : null,
    orderNumber: typeof callback.orderNumber === "string"
      ? callback.orderNumber.slice(0, 200)
      : null,
  };
  return await rpc("settle_recharge", {
    p_id: recharge.id,
    p_reference: recharge.reference,
    p_amount: tx.amount,
    p_currency: tx.currency,
    p_order_number: String(orderNumber),
    p_status: status,
    p_event_key: eventKey,
    p_payload: { verified: verifiedEvent, callback: safeCallback },
  });
}
export async function findRecharge(id: string) {
  const { data, error } = await admin.from("recharge_requests").select("*").eq(
    "id",
    id,
  ).single();
  if (error) throw new HttpError(404, "Recharge introuvable.");
  return data;
}
