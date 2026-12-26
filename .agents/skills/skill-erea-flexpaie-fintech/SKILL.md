---
name: skill-erea-flexpaie-fintech
description: Expert en intégration FinTech RDC, passerelle Flexpaie (Mobile Money M-Pesa, Orange Money, Airtel Money, Afrimoney) et gestion comptable du portefeuille eREA (Wallet Pro, séquestre, commission 20 % réglable par l'admin, CDF uniquement). Utilise cette compétence pour implémenter des flux de paiement, sécuriser les webhooks, réconcilier les transactions et gérer les soldes.
---

# Compétence FinTech RDC & Passerelle Flexpaie eREA

Cette compétence est le guide de référence pour tout ce qui concerne les flux financiers, la passerelle de paiement **Flexpaie**, les transactions Mobile Money en République Démocratique du Congo (RDC) et la gestion comptable du portefeuille interne (**Wallet Pro**) de l'écosystème eREA.

---

## Quand utiliser cette compétence

- Intégration ou modification des flux de paiement Mobile Money et Carte Bancaire dans les applications Flutter ou l'Edge Function `flexpaie-pay`.
- Implémentation, traitement ou sécurisation de l'Edge Function de callback asynchrone `flexpaie-webhook`.
- Vérification de l'état d'une transaction via l'endpoint de contrôle `apicheck.flexpaie.com`.
- Implémentation du système de recharge de portefeuille pour les professionnels (`wallet_transactions`).
- Application de la règle de commissionnement marketplace (20% par défaut) et prélèvement sur solde.
- Gestion de la règle du solde minimum de garantie (`Solde_Wallet ≥ S_min`) conditionnant le passage en statut **Live**.
- Montants en **CDF uniquement** (francs congolais entiers) ; les anciennes lignes USD sont archivées pour rapprochement manuel.
- Résolution des litiges de paiement, réconciliation comptable et gestion des remboursements.

---

## Spécifications Techniques de l'API Flexpaie (v2.0)

### 1. Paramètres Marchand & Endpoints Officiels
- **Code Marchand** : secret `FLEXPAIE_MERCHANT_CODE` (jamais dans le dépôt, qui est public)
- **Paiement Mobile Money** : `https://corporateapi.flexpay.cd/api/rest/v1/paymentService` (Méthode `POST`)
- **Paiement Carte Bancaire** : même adresse, `type` = `2` (non utilisé par eREA)
- **Vérification de Statut** : `https://apicheck.flexpaie.com/api/rest/v1/check/{orderNumber}` (Méthode `GET`)

### 2. Format de la Requête de Paiement (Mobile Money)
L'envoi se fait au format JSON avec le header `Authorization: Bearer <FLEXPAIE_BEARER_TOKEN>` :
```json
{
  "merchant": "<FLEXPAIE_MERCHANT_CODE>",
  "type": "1",
  "reference": "EREA_TX_xxxxxxxxxxxx",
  "phone": "243891234567",
  "amount": "25000",
  "currency": "CDF",
  "callback_url": "https://<PROJECT_REF>.supabase.co/functions/v1/flexpaie-webhook"
}
```

> **Attention Format Téléphone** : L'API Flexpaie exige le numéro sous format `243XXXXXXXXX` (12 chiffres, sans signe `+` initial). Le helper de normalisation doit retirer systématiquement le `+` ou le `0` initial avant l'envoi.

### 3. Cycle de Vie d'une Transaction
```text
[Initiation client/pro]
       │
       ▼
[Edge Function: flexpaie-pay] ──► Inscription statut 'pending' dans DB
       │
       ▼
[Push USSD Opérateur RDC] (Vodacom M-Pesa / Orange Money / Airtel Money / Africell)
       │
       ▼ (L'utilisateur valide son code PIN sur son téléphone)
[Callback Asynchrone Webhook] ──► [Edge Function: flexpaie-webhook]
       │
       ▼
[Vérification signature & idempotence]
       │
   ┌───┴───────────────────────────────┐
   ▼ (Succès: code = '0')               ▼ (Échec / Annulation)
[Crédit/Débit Wallet Pro]          [Notification d'échec & libération]
[Mise à jour statut 'completed']   [Mise à jour statut 'failed']
```

---

## Règles Métiers Comptables eREA

### 1. Règle du Solde Minimum (`S_min`)
- Pour qu'un artisan puisse activer son bouton **Live** dans `apps/erea_pro`, son portefeuille doit satisfaire :
  $$\text{Solde\_Wallet} \ge S_{min}$$
- Si son solde passe sous ce seuil (par exemple après plusieurs commissions prélevées), l'accès au statut Live est bloqué avec incitation immédiate à recharger via Flexpaie.
- $S_{min}$ est fixé à **5 000 CDF** (trigger `enforce_pro_wallet_threshold_policy`).
- Pendant la promotion de lancement (`app_settings.promo_live_enabled`), le plancher devient $-\text{promo\_debt\_limit\_cdf}$ (dette maximale, 50 000 CDF par défaut). Toute règle d'éligibilité passe par `app_private.wallet_floor(app_settings)` : ne jamais recoder la condition.

### 2. Prélèvement Automatique de la Commission (20%)
- Pour les courses en espèces (cash payé directement au prestataire) :
  $$\text{Commission} = \text{Total\_Devis} \times \text{commission\_rate}$$
- Le taux est figé dans le devis (`order_quotes.commission_rate`) ; l'assiette est le total (tarif + déplacement + majoration de nuit).
- Dès que le pro clique sur **Terminer**, la commission est automatiquement débitée de son portefeuille électronique.
- Si le solde devient négatif, le compte est restreint jusqu'à régularisation.

### 3. CDF uniquement
- Toute nouvelle opération est en **CDF** : les triggers `enforce_cdf_money` refusent les autres devises.
- Les montants payés en espèces sont arrondis au multiple de **500 CDF** supérieur.
- Format d'affichage : `70 000 CDF`, sans décimales (`app_private.cdf()` côté SQL).

---

## Sécurité & Anti-Modèles

- ❌ **Ne jamais appeler l'API Flexpaie directement depuis Flutter** : Le token Bearer secret de Flexpaie ne doit JAMAIS résider dans l'application mobile. Tout appel doit transiter par l'Edge Function Supabase `flexpaie-pay`.
- ❌ **Protection anti-rejeu (Replay Attacks)** : Le webhook doit vérifier si `orderNumber` ou `reference` a déjà été traité avec succès avant de créditer un compte.
- ❌ **Transactions concurrentes sans verrou** : Lors du crédit ou débit d'un wallet, utiliser une transaction SQL avec `SELECT ... FOR UPDATE` pour éviter les conditions de concurrence (race conditions).
- ❌ **Suppression de logs** : Conserver chaque payload reçu de Flexpaie dans une table d'audit `payment_events` pour traçabilité en cas de contestation bancaire.
