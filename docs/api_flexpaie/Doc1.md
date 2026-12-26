# FlexPaie : réglages utilisés par eREA

Ce fichier remplace l'ancienne note d'accès. Le dépôt est public : aucun jeton, mot de passe ni code marchand réel ne doit y être écrit. `Doc2.md` et `Doc3.md` décrivent les anciennes versions de l'API et ne servent plus de référence.

## Adresses

| Usage | Adresse |
| :--- | :--- |
| Demande de paiement (Mobile Money) | `https://corporateapi.flexpay.cd/api/rest/v1/paymentService` |
| Vérification d'une transaction | `https://apicheck.flexpaie.com/api/rest/v1/check/{orderNumber}` |

L'ancienne adresse `backend.flexpay.cd` ne répond plus depuis la mi-décembre 2026.

## Secrets Supabase (Edge Functions > Secrets)

| Nom | Contenu |
| :--- | :--- |
| `FLEXPAIE_MERCHANT_CODE` | Code marchand donné par FlexPaie |
| `FLEXPAIE_BEARER_TOKEN` | Jeton du même marchand (avec ou sans le préfixe `Bearer`) |

Les deux valeurs changent toujours ensemble. Avant de changer de marchand, laisser le rapprochement automatique finir les recharges en attente : le nouveau jeton peut ne pas voir les transactions de l'ancien marchand.

## Points à respecter

- La demande envoie `callback_url` (et non `callbackUrl`, nom de l'ancienne version).
- Le callback n'est pas signé : il déclenche seulement une vérification. Un compte n'est crédité que si `check` confirme la référence, le montant et la devise.
- Constaté le 26/12/2026 : `check` ne renvoie pas `orderNumber` et met son propre numéro dans `reference`, à la place de la référence eREA. Ce numéro n'est accepté que si FlexPaie l'a donné en réponse à notre demande.
- Statuts : 0 réussi, 1 échoué, 2 en attente, 3 et 4 remboursement, 5 annulé par le marchand.
- Sans réponse claire de FlexPaie, la recharge passe en « à vérifier » et n'est jamais renvoyée.

Code : `supabase/functions/_shared/flexpaie_protocol.ts`. Tests : `deno test supabase/functions/_shared/`.
