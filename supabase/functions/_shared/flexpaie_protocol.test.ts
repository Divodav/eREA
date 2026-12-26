import {
  cleanToken,
  mobileMoneyBody,
  PAYMENT_URL,
  providerMessage,
  readPaymentResponse,
  tokenShape,
  transactionMismatch,
  transactionStatus,
} from "./flexpaie_protocol.ts";

function equal(actual: unknown, expected: unknown) {
  const [a, b] = [JSON.stringify(actual), JSON.stringify(expected)];
  if (a !== b) throw new Error(`obtenu ${a}, attendu ${b}`);
}

const recharge = {
  reference: "EREA_0123456789abcdef0123456789abcdef",
  amount: 15000,
  currency: "CDF",
  orderNumber: "9bsTX7qXdpQe243810000000",
  orderNumberTrusted: true,
};
const tx = {
  reference: recharge.reference,
  orderNumber: recharge.orderNumber,
  amount: "15000.0",
  amountCustomer: "15300.0",
  currency: "CDF",
  status: "0",
};

Deno.test("la demande suit l'API v2.0 (adresse et champ callback_url)", () => {
  equal(
    PAYMENT_URL,
    "https://corporateapi.flexpay.cd/api/rest/v1/paymentService",
  );
  equal(
    mobileMoneyBody({
      merchant: "TEST",
      reference: recharge.reference,
      phone: "243810000000",
      amount: 15000,
      currency: "CDF",
      callbackUrl: "https://exemple.test/webhook",
    }),
    {
      merchant: "TEST",
      type: "1",
      reference: recharge.reference,
      phone: "243810000000",
      amount: "15000",
      currency: "CDF",
      callback_url: "https://exemple.test/webhook",
    },
  );
});

Deno.test("demande acceptée : en attente du code PIN", () => {
  const result = readPaymentResponse(200, { code: "0", orderNumber: "abc123" });
  equal([result.status, result.orderNumber], ["pending", "abc123"]);
  equal(readPaymentResponse(200, { code: 0, orderNumber: "x1y" }).status, "pending");
});

Deno.test("refus explicite : échec avec le motif, sans numéro de téléphone", () => {
  const result = readPaymentResponse(200, {
    code: "1",
    message: "Numéro 243810000000 invalide",
  });
  equal([result.status, result.message], ["failed", "Numéro ••• invalide"]);
  equal(providerMessage(null), "");
});

Deno.test("jeton ou format refusé : échec, aucun débit lancé", () => {
  for (const http of [400, 401, 403, 404, 422]) {
    equal(readPaymentResponse(http, null).status, "failed");
  }
});

Deno.test("réponse ambiguë : jamais présentée comme un échec", () => {
  equal(readPaymentResponse(200, {}).status, "unknown");
  equal(readPaymentResponse(200, { code: "0" }).status, "unknown");
  equal(readPaymentResponse(200, null).status, "unknown");
  equal(readPaymentResponse(409, null).status, "unknown");
  equal(readPaymentResponse(500, { code: "0", orderNumber: "abc" }).status, "unknown");
  equal(readPaymentResponse(504, "<html>").status, "unknown");
});

Deno.test("statuts de vérification v2.0", () => {
  equal(
    ["0", "1", "2", "3", "4", "5", 0, "9", null].map(transactionStatus),
    ["success", "failed", "pending", "failed", "failed", "failed", "success", "pending", "pending"],
  );
});

Deno.test("la transaction doit correspondre à la recharge", () => {
  equal(transactionMismatch(tx, recharge), null);
  const { orderNumber: _, ...withoutOrder } = tx;
  equal(transactionMismatch(withoutOrder, recharge), null);
  equal(transactionMismatch({ ...tx, orderNumber: "autre" }, recharge), "orderNumber");
  equal(transactionMismatch({ ...tx, reference: "EREA_autre" }, recharge), "reference");
  equal(transactionMismatch({ ...tx, amount: "150.0" }, recharge), "amount");
  equal(transactionMismatch({ ...tx, amount: undefined }, recharge), "amount");
  equal(transactionMismatch({ ...tx, currency: "USD" }, recharge), "currency");
});

Deno.test("référence remplacée par le numéro FlexPaie : acceptée seulement s'il vient de notre demande", () => {
  const { orderNumber: _, ...rest } = tx;
  const observed = { ...rest, reference: recharge.orderNumber };
  equal(transactionMismatch(observed, recharge), null);
  equal(
    transactionMismatch(observed, { ...recharge, orderNumberTrusted: false }),
    "reference",
  );
  equal(transactionMismatch({ ...observed, reference: "" }, recharge), "reference");
});

Deno.test("jeton copié d'un mail : préfixe, guillemets et espaces retirés", () => {
  for (const value of ["aa.bb.cc", " Bearer aa.bb.cc\n", '"Bearer aa.\nbb.cc"', "aa.bb .cc\u200b"]) {
    equal(cleanToken(value), "aa.bb.cc");
  }
  equal(cleanToken(undefined), "");
});

Deno.test("la forme du jeton n'en révèle pas la valeur", () => {
  const token = `aaaa.${btoa(JSON.stringify({ exp: 1893456000, sub: "secret" })).replace(/=+$/, "")}.cccc`;
  const shape = tokenShape(token);
  equal([shape.parts.length, shape.readable, shape.expires], [3, true, "2030-01-01"]);
  if (JSON.stringify(shape).includes("secret")) throw new Error("valeur divulguée");
  equal(tokenShape("aaaa").readable, false);
});
