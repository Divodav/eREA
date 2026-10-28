# Documentation FlexPay  
## API de Paiement Card

**Auteur :** Hervé Kemfumi  
**Date :** 23/06/2021  
**Révision :** 1.1  

---

# Informations du document

| Champ | Valeur |
|---|---|
| Client Name | Infoset Group |
| Project Name | FlexPay |
| Project ID | |
| File system | |

---

# Document Control

| Date | Version | Description des changements | Auteur |
|---|---:|---|---|
| 23.06.2021 | 1.0 | Création du document | Hervé Kemfumi |
| 18.11.2022 | 1.1 | Payment service avec json et redirection | Hervé Kemfumi |

---

# Note de confidentialité

Ce document est une propriété privée et confidentielle de Infoset sarl, qui le met à la disposition des utilisateurs de la plateforme de paiement FlexPay pour des raisons d’intégration seulement.

Etant donné que les informations continues dans ce document sont privées et confidentielles, elles ne peuvent être partagées qu’avec les personnes autorisées par Infoset sarl.

Aucun autre usage de ces informations ne doit être fait sans une autorisation explicite de Infoset sarl.

---

# Table des matières

- [Introduction](#introduction)
- [Payment Service V1](#payment-service-v1)
  - [Description champs de la requête](#description-champs-de-la-requête)
  - [Résultat Callback URL](#résultat-callback-url)
- [Payment Service V2](#payment-service-v2)
  - [Générer l’URL de paiement](#générer-lurl-de-paiement)
  - [Requête](#requête)
  - [Réponse](#réponse)
  - [Exemple](#exemple)
- [Check transaction](#check-transaction)
  - [Description champs de la requête](#description-champs-de-la-requête-2)
  - [Réponse](#réponse-1)
  - [Exemple](#exemple-1)

---

# Introduction

Ce document décrit l’API, **Application Programming Interface**, utilisée par les Marchands Corporates pour se connecter à FlexPay en vue d’effectuer des transactions par carte bancaire, **Visa** et **MasterCard**.

Cet API donne accès à deux interfaces :

1. L’interface de l’envoi de la requête, appelée **Payment Service**.
2. L’interface de vérification de la transaction, appelée **Check transaction**.

---

# Payment Service V1

Cette interface permet d’envoyer une requête de redirection de paiement à FlexPay.

## Informations générales

| Élément | Valeur |
|---|---|
| URL | `http://cardpayment.xxxxxxx.cd/v1/pay` |
| Method | `POST` |

---

## Description champs de la requête

| Champ | Description | Exemple | Obligatoire ? |
|---|---|---|---|
| authorization | Le token d’autorisation | `xxxxxxxxxxxxxxxx` | o |
| merchant | Le code Marchand FlexPay | `SCOPA` | o |
| reference | La référence de la transaction | `MM0000XXFFR159` | o |
| amount | Le montant de la transaction | `100` | o |
| currency | La devise de la transaction :<br>CDF : Franc Congolais<br>USD : dollars Américain | `USD` | o |
| description | La description de la transaction | `payment transaction description` | |
| callback_url | L’url de retour où le résultat de la transaction sera envoyé en tâche de fond avec la référence et le statut de la transaction | `https://abcd.efgh.cd/callback` | o |
| approve_url | L’url de redirection si l’opération est approuvée | `https://abcd.efgh.cd/approve` | o |
| cancel_url | L’url de redirection si l’opération a été annulée par le client, en cliquant sur le bouton annuler | `https://abcd.efgh.cd/cancel` | o |
| decline_url | L’url de redirection si l’opération a échoué | `https://abcd.efgh.cd/decline` | o |

---

## Résultat Callback URL

Une requête est envoyée à l’URL de callback pour donner le statut de la transaction.

| Élément | Valeur |
|---|---|
| Méthode | `POST` |
| Format | `JSON` |

### Description champs résultat

| Champ | Description | Exemple |
|---|---|---|
| code | Le code résultat de la transaction.<br>0 : la transaction a été traitée avec succès<br>Autre : la transaction n’a pas réussi | `0` |
| reference | La référence envoyée lors de la requête | `MM0000XXFFR159` |
| provider_reference | La référence de la transaction de l’opérateur en cas de succès | `7KI81020PHS` |
| orderNumber | Le code de la transaction généré par FlexPay | `9bsTX7qXdpQe243815877848` |

### Exemple

#### Résultat

```json
{
  "code": "0",
  "reference": "MLOPN5472452",
  "provider_reference": "7KI81020PHS",
  "orderNumber": "9bsTX7qXdpQe243815877848"
}
```

---

# Payment Service V2

Cette interface permet d’envoyer une requête de paiement à FlexPay.

Ce paiement va se faire en deux étapes :

1. Générer l’URL de paiement.
2. Redirection vers la page de paiements.

---

## Générer l’URL de paiement

| Élément | Valeur |
|---|---|
| URL | `http://cardpayment.xxxxxxx.cd/v2/pay` |
| Method | `POST` |
| Format | `JSON` |

---

## Requête

### Description champs de la requête

| Champ | Description | Exemple | Obligatoire ? |
|---|---|---|---|
| authorization | Le token d’autorisation | `xxxxxxxxxxxxxxxx` | o |
| merchant | Le code Marchand FlexPay | `SCOPA` | o |
| reference | La référence de la transaction | `MM0000XXFFR159` | o |
| amount | Le montant de la transaction | `100` | o |
| currency | La devise de la transaction :<br>CDF : Franc Congolais<br>USD : dollars Américain | `USD` | o |
| description | La description de la transaction | `payment transaction description` | |
| callback_url | L’url de retour où le résultat de la transaction sera envoyé en tâche de fond avec la référence et le statut de la transaction | `https://abcd.efgh.cd/callback` | o |
| approve_url | L’url de redirection si l’opération est approuvée | `https://abcd.efgh.cd/approve` | o |
| cancel_url | L’url de redirection si l’opération a été annulée par le client, en cliquant sur le bouton annuler | `https://abcd.efgh.cd/cancel` | o |
| decline_url | L’url de redirection si l’opération a échoué | `https://abcd.efgh.cd/decline` | o |

---

## Réponse

### Description champs de la réponse

| Champ | Description | Exemple | Obligatoire ? |
|---|---|---|---|
| code | Ce code donne le statut de la requête envoyée.<br>0 : pour la requête bien envoyée<br>1 : en cas de problème | `0` | o |
| message | Description de la réponse | `Redirection en cours` | o |
| orderNumber | La référence de la transaction | `LeR4frf045091721` | o |
| url | L’url de redirection vers la page de paiement si le code renvoyé est 0 | `https://xxxxxxxx.com` | o |

---

## Exemple

### Requête

```json
{
  "authorization": "Bearer xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
  "merchant": "SCOPA",
  "reference": "TEST0014521",
  "amount": "10",
  "currency": "USD",
  "description": "Tests de paiement",
  "callback_url": "https://xxxxxx/callback.com",
  "approve_url": "https://xxxxxx/approve.com",
  "cancel_url": "https://xxxxxxxx/cancel.com",
  "decline_url": "https://xxxxxxxx/decline.com"
}
```

### Réponse

```json
{
  "code": "0",
  "message": "Redirection en cours",
  "orderNumber": "LeR4frf04509172137498452",
  "url": "https://xxxxxxxxxxxxxxx.com"
}
```

---

# Check transaction

Cette interface permet de vérifier l’état d’une requête de paiement envoyée à FlexPay.

## Informations générales

| Élément | Valeur |
|---|---|
| URL | `http://ip:port/api/rest/v1/check/orderNumber` |
| Method | `GET` |

---

## Description champs de la requête

| Champ | Description | Exemple | Obligatoire ? |
|---|---|---|---|
| Header | | | |
| Authorization | Le token d’autorisation | `Bearer xxxxxxxxxxxxxxxx` | o |
| Body | | | |
| orderNumber | Le code de la transaction généré par FlexPay lors de la requête de paiement | `9bsTX7qXdpQe243815877848` | o |

---

## Réponse

### Description champs de la réponse

| Champ | Description | Exemple |
|---|---|---|
| Code | Ce code donne le statut de la requête envoyée.<br>0 : pour la requête bien envoyée<br>1 : en cas de problème | `0` |
| Message | Ce code donne la description de la réponse | `Une transaction a été trouvée` |
| Transaction | | |
| reference | La référence de la transaction envoyée | `MLOPN5472458` |
| orderNumber | Le code de la transaction généré par FlexPay lors de la requête de paiement | `9bsTX7qXdpQe243815877848` |
| status | Ce code donne le statut de la transaction.<br>0 : pour une transaction traitée avec succès<br>1 : pour une transaction qui n’a pas abouti | `0` |
| amount | Le montant de la transaction envoyé | |
| amountCustomer | Le montant total que le client va payer | `5000` |
| currency | La devise de la transaction | `USD` |
| createdAt | Date de création de la transaction | `06-02-2021 17:32:46` |

---

## Exemple

### Requête

```text
http://x.x.x.x:port/api/rest/v1/check/Qrk6ZaXts5Mv243850237175
```

### Réponse : transaction trouvée

```json
{
  "code": "0",
  "message": "Une transaction trouvée",
  "transaction": {
    "orderNumber": "9bsTX7qXdpQe243815877848",
    "reference": "MMO00012",
    "amount": "50.0",
    "amountCustomer": "51.0",
    "currency": "CDF",
    "createdAt": "06-02-2021 17:32:46",
    "status": "0"
  }
}
```

### Réponse : aucune transaction trouvée

```json
{
  "code": "1",
  "message": "Aucune transaction trouvée",
  "transaction": null
}
```