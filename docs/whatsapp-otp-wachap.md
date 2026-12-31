# Envoi du code WhatsApp par WaChap

La fonction Edge `send-whatsapp-otp` (Send SMS Hook de Supabase Auth) peut envoyer le code par **WaChap** au lieu de Kapso. Supabase Auth garde seul la création, l'expiration, le renouvellement et la vérification des codes. Rien ne change dans les applications.

## Ce qui change

| | Kapso (par défaut) | WaChap |
| --- | --- | --- |
| Envoi | API Meta, modèle d'authentification approuvé | Message texte depuis un numéro relié à WaChap |
| Conditions | Portefeuille Meta vérifié, modèle approuvé | Forfait WaChap actif, numéro relié et connecté |
| Message | Modèle Meta avec bouton « Copier le code » | « Votre code eREA : 123456 … valable 5 minutes … » |

WaChap relie le numéro comme un appareil connecté à WhatsApp (QR code). WhatsApp peut bloquer un numéro utilisé ainsi pour des envois automatiques : utiliser un numéro réservé à eREA, ni un numéro personnel ni celui du support.

## Mise en place

1. Forfait WaChap actif (Essentiel : 1 numéro, 5 000 messages par mois).
2. Dans WaChap, **Comptes WhatsApp > Ajouter un compte**, relier le numéro réservé à eREA (scan du QR depuis le téléphone), puis copier son **ID du compte**.
3. Copier la **clé secrète (sk)** de WaChap.
4. Secrets Supabase (jamais dans le code ni dans le chat) :

```bash
supabase secrets set \
  WHATSAPP_OTP_PROVIDER=wachap \
  WACHAP_API_KEY=sk_... \
  WACHAP_ACCOUNT_ID=... \
  WHATSAPP_OTP_TTL_MINUTES=5
```

5. Déployer la fonction : `supabase functions deploy send-whatsapp-otp --no-verify-jwt`.
6. Tester avec un seul numéro avant d'ouvrir à tous.

`WHATSAPP_OTP_TTL_MINUTES` doit correspondre à la durée de validité réglée dans Supabase Auth (300 s = 5 minutes).

## Revenir à Kapso

- **Retour complet :** `supabase secrets set WHATSAPP_OTP_PROVIDER=kapso` (ou supprimer le secret).
- **Retour automatique :** `WHATSAPP_OTP_FALLBACK=kapso` fait retenter par Kapso quand WaChap est indisponible (clé refusée, compte déconnecté, forfait expiré, quota atteint). Il ne sert que si Kapso est configuré et son modèle approuvé par Meta.

## Erreurs vues par l'utilisateur

| Cas WaChap | Message |
| --- | --- |
| Clé refusée, compte introuvable ou déconnecté, forfait ou quota épuisé | « L'envoi du code WhatsApp est momentanément indisponible… » |
| Numéro sans WhatsApp | « Ce numéro ne semble pas utiliser WhatsApp… » |
| Trop d'envois | « Trop d'envois vers ce numéro… » |

Chaque envoi est noté dans `whatsapp_otp_sends` ; en cas d'échec, `error_code` commence par le fournisseur (`wachap:ACCOUNT_NOT_FOUND`, `kapso:131026`…).

## Tests

`deno test supabase/functions/send-whatsapp-otp/logic.test.ts` : choix du fournisseur, message WaChap, lecture des réponses et des erreurs WaChap (aucun envoi réel).
