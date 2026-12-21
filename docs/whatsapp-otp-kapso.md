# Connexion par code WhatsApp (Supabase Auth + Kapso)

## Principe

| Rôle | Qui |
|---|---|
| Génération, expiration et validation du code, tentatives, comptes, sessions | **Supabase Auth** (`signInWithOtp`, `updateUser({phone})`, `verifyOtp`) |
| Envoi du code sur WhatsApp | **Kapso** (API Meta WhatsApp), appelé par la fonction Edge `send-whatsapp-otp` |
| Interception du code | **Send SMS Hook** de Supabase Auth → `send-whatsapp-otp` |

Aucun code n'est créé ni vérifié par eREA. La fonction vérifie la signature du hook (standard webhooks), normalise le numéro en E.164, n'accepte que les indicatifs autorisés (`+243` par défaut), limite les envois par numéro (5 par heure, 10 par jour, en plus des limites de Supabase Auth), puis envoie le modèle WhatsApp de catégorie **AUTHENTICATION**.

Les autres méthodes (email + mot de passe, Google, Apple) ne changent pas.

## Parcours dans les apps

- **Connexion** : écran de connexion → « Continuer avec WhatsApp » → numéro → code à 6 chiffres. Fonctionne pour tout compte dont le numéro est vérifié.
- **Inscription** : onglet Inscription → « S'inscrire avec WhatsApp » → nom, numéro, conditions → code. Le compte est créé dans la bonne app (client ou pro).
- **Vérification du numéro d'un compte existant** (email, Google, Apple) : Profil → « Vérifier mon numéro sur WhatsApp ». Après le code, le numéro sert aussi à se connecter.

Un numéro n'est enregistré comme vérifié (`profiles.phone_verified_at`) qu'après le code. Si un autre compte avait saisi ce numéro sans jamais le prouver, il le perd et reçoit une notification lui demandant d'ajouter son propre numéro.

## Mise en service

### 1. Kapso et Meta

1. Créer un compte Kapso (offre gratuite, sans abonnement), connecter le numéro WhatsApp Business d'eREA. Meta facture ensuite chaque message d'authentification à l'usage.
2. Le portefeuille Meta Business doit être vérifié et le compte WhatsApp au moins au niveau Tier 1 (exigence Meta pour les modèles d'authentification).
3. Créer et faire approuver un modèle de catégorie `AUTHENTICATION` avec bouton « copier le code » (`COPY_CODE`), langue `fr`, expiration du code 5 minutes. Exemple de nom : `erea_code_connexion`.
4. Noter : la clé API du projet Kapso, l'identifiant du numéro (`phone_number_id`) et le nom exact du modèle.

### 2. Secrets de la fonction (jamais dans le dépôt)

```bash
supabase secrets set --project-ref <ref> \
  KAPSO_API_KEY=... \
  KAPSO_PHONE_NUMBER_ID=... \
  KAPSO_OTP_TEMPLATE_NAME=erea_code_connexion \
  KAPSO_OTP_TEMPLATE_LANG=fr \
  WHATSAPP_OTP_COUNTRY_CODES=243
```

`SEND_SMS_HOOK_SECRET` est créé à l'étape 4 puis ajouté de la même façon.

### 3. Base et fonction

1. Appliquer la migration `supabase/migrations/20261221210000_whatsapp_otp_kapso.sql`.
2. Déployer la fonction : `supabase functions deploy send-whatsapp-otp --project-ref <ref> --no-verify-jwt`.

### 4. Supabase Auth (tableau de bord)

1. **Authentication → Sign In / Providers → Phone** : activer le fournisseur téléphone et **Enable phone confirmations**. Laisser « Enable phone signup » activé pour l'inscription par WhatsApp.
2. **SMS OTP Expiry** : 300 secondes (comme le modèle Meta). Longueur : 6 chiffres.
3. **Authentication → Hooks → Send SMS** : type HTTPS, URL `https://<ref>.supabase.co/functions/v1/send-whatsapp-otp`, générer le secret, puis le copier dans `SEND_SMS_HOOK_SECRET` (étape 2).
4. **Rate limits** : ajuster « SMS sent per hour » (30 par défaut pour tout le projet) au volume attendu.

### 5. Ordre de mise en production

1. Migration, puis fonction et secrets, puis réglages Auth.
2. Tester avec un vrai numéro (connexion, inscription, vérification depuis le profil, renvoi du code).
3. Publier les apps (la lecture du profil inclut `phone_verified_at`, qui n'existe qu'après la migration).

## Erreurs gérées

| Cas | Message dans l'app |
|---|---|
| Code faux ou expiré | « Code incorrect ou expiré… » |
| Connexion avec un numéro non lié | « Aucun compte eREA n'est lié à ce numéro WhatsApp… » |
| Renvoi trop rapide (60 s) ou trop de codes | « Patientez une minute… » / « Trop de codes demandés pour ce numéro… » |
| Numéro hors RDC | « La connexion par WhatsApp est réservée aux numéros de la RDC (+243). » |
| Numéro sans WhatsApp | « Ce numéro ne semble pas utiliser WhatsApp… » |
| Kapso indisponible, crédit Meta épuisé, compte en revue | « L'envoi du code WhatsApp est momentanément indisponible… » |

Chaque envoi est journalisé dans `app_private.whatsapp_otp_sends` (30 jours, lecture réservée au service_role).

## Tests

- `supabase/functions/send-whatsapp-otp/logic.test.ts` (`deno test`) : normalisation E.164, indicatifs, corps Kapso, erreurs.
- `packages/erea_mobile/test/whatsapp_auth_test.dart` : boutons, envoi, saisie et renvoi du code, inscription.
