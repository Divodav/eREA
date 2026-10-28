# Documentation FlexPay  
## API de Paiement

**Auteurs :**  
- Jacques Mpundu  
- Hervé Kemfumi  

**Date :** 25/02/2021  
**Révision :** 1.3  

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

| Date | Version | Description des changements | Auteurs |
|---|---:|---|---|
| 18.11.2020 | 1.0 | Création du document | Jacques Mpundu<br>Hervé Kemfumi |
| 24.11.2020 | 1.1 | Changement de format, ajout de la note de confidentialité et Workflow | Jacques Mpundu |
| 12.02.2021 | 1.2 | Ajout du token de sécurité dans les requêtes | Hervé Kemfumi |
| 25.02.2021 | 1.3 | Ajout `orderNumber` dans les résultats de la transaction et dans la réponse de la vérification d’une transaction | Hervé Kemfumi |
| 04.03.2021 | 1.4 | Ajout du module de paiement vers un numéro de téléphone pour les marchands | Hervé Kemfumi |

---

# Note de confidentialité

Ce document est une propriété privée et confidentielle de Infoset sarl, qui le met à la disposition des utilisateurs de la plateforme de paiement FlexPay pour des raisons d’intégration seulement.

Etant donné que les informations continues dans ce document sont privées et confidentielles, elles ne peuvent être partagées qu’avec les personnes autorisées par Infoset sarl.

Aucun autre usage de ces informations ne doit être fait sans une autorisation explicite de Infoset sarl.

---

# Table des matières

- [Introduction](#introduction)
- [Payment Service](#payment-service)
  - [Description champs de la requête](#description-champs-de-la-requête)
  - [Réponse](#réponse)
  - [Résultat](#résultat)
- [Check transaction](#check-transaction)
  - [Description champs de la requête](#description-champs-de-la-requête-1)
  - [Réponse](#réponse-1)
- [Merchant Pay out Service](#merchant-pay-out-service)
  - [Description champs de la requête](#description-champs-de-la-requête-2)
  - [Réponse](#réponse-2)
  - [Résultat](#résultat-1)

---

# Introduction

Ce document décrit l’API, **Application Programming Interface**, utilisée par les Marchands Corporates pour se connecter à FlexPay en vue d’effectuer des transactions mobile money.

Cet API donne accès à deux interfaces :

1. L’interface de l’envoi de la requête, appelée **Request Service**.
2. L’interface de vérification de la transaction, appelée **Check transaction**.

---

# Payment Service

Cette interface permet d’envoyer une requête de paiement à FlexPay.

## Informations générales

| Élément | Valeur |
|---|---|
| URL | `http://ip:port/api/rest/v1/paymentService` |
| Method | `POST` |
| Format | `JSON` |

---

## Description champs de la requête

| Champ | Description | Exemple | Obligatoire ? |
|---|---|---|---|
| Header | | | |
| Authorization | Le token d’autorisation | `Bearer xxxxxxxxxxxxxxxx` | o |
| Body | | | |
| merchant | Le code Marchand FlexPay | `SCOPA` | o |
| type | Le type de la transaction :<br>1 : mobile money<br>2 : carte bancaire | `1` | o |
| reference | La référence de la transaction | `MM0000159` | o |
| phone | Le numéro de téléphone du client qui paie | `243891234567` | o |
| amount | Le montant de la transaction | `100` | o |
| currency | La devise de la transaction :<br>CDF : Franc Congolais<br>USD : dollars Américain | `CDF` | o |
| callbackUrl | L’url de retour où le résultat de la transaction sera envoyé | `https://abcd.efgh.cd` | o |

---

## Réponse

### Description champs de la réponse

| Champ | Description | Exemple |
|---|---|---|
| code | Ce code donne le statut de la requête envoyée.<br>0 : pour la requête bien envoyée<br>1 : en cas de problème | `0` |
| message | Ce code donne la description de la réponse | `Transaction envoyée avec succès. Veuillez valider le push message` |
| orderNumber | Le code de la transaction généré par FlexPay | `9bsTX7qXdpQe243815877848` |

---

## Résultat

Une requête est envoyée à l’URL de callback pour donner le statut de la transaction.

### Description champs résultat

| Champ | Description | Exemple |
|---|---|---|
| Code | Le code résultat de la transaction.<br>0 : la transaction a été traitée avec succès<br>Autre : la transaction n’a pas réussi | `0` |
| Reference | La référence envoyée lors de la requête | `MLOPN5472458` |
| Provider_reference | La référence de la transaction de l’opérateur en cas de succès | `7KI81020PHS` |
| orderNumber | Le code de la transaction généré par FlexPay | `9bsTX7qXdpQe243815877848` |

---

## Exemple

### Requête

```json
{
  "merchant": "SCOPA",
  "type": "1",
  "phone": "243891234567",
  "reference": "MLOPN5472458",
  "amount": "100",
  "currency": "CDF",
  "callbackUrl": "https://abcd.efgh.cd"
}
```

### Réponse

```json
{
  "code": "0",
  "message": "Transaction envoyée avec succès. Veuillez valider le push message",
  "orderNumber": "9bsTX7qXdpQe243815877848"
}
```

### Résultat

```json
{
  "code": "0",
  "reference": "MLOPN5472452",
  "provider_reference": "7KI81020PHS",
  "orderNumber": "9bsTX7qXdpQe243815877848"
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

---

# Merchant Pay out Service

Cette interface permet à un marchand d’envoyer, à partir de son compte, de l’argent électronique vers un numéro de téléphone qui a un compte mobile money.

## Informations générales

| Élément | Valeur |
|---|---|
| URL | `http://ip:port/api/rest/v1/merchantPayOutService` |
| Method | `POST` |
| Format | `JSON` |

---

## Description champs de la requête

| Champ | Description | Exemple | Obligatoire ? |
|---|---|---|---|
| Header | | | |
| Authorization | Le token d’autorisation | `Bearer xxxxxxxxxxxxxxxx` | o |
| Body | | | |
| merchant | Le code Marchand FlexPay | `SCOPA` | o |
| type | Le type de la transaction :<br>1 : mobile money<br>2 : carte bancaire | `1` | o |
| reference | La référence de la transaction | `MM0000159` | o |
| phone | Le numéro de téléphone du client qui recevra de l’argent électronique | `243891234567` | o |
| amount | Le montant de la transaction | `100` | o |
| currency | La devise de la transaction :<br>CDF : Franc Congolais<br>USD : dollars Américain | `CDF` | o |
| callbackUrl | L’url de retour où le résultat de la transaction sera envoyé | `https://abcd.efgh.cd` | o |

---

## Réponse

### Description champs de la réponse

| Champ | Description | Exemple |
|---|---|---|
| code | Ce code donne le statut de la requête envoyée.<br>0 : pour la requête bien envoyée<br>1 : en cas de problème | `0` |
| message | Ce code donne la description de la réponse | `Transaction envoyée avec succès.` |
| orderNumber | Le code de la transaction généré par FlexPay | `9bsTX7qXdpQe243815877848` |

---

## Résultat

Une requête est envoyée à l’URL de callback pour donner le statut de la transaction.

### Description champs résultat

| Champ | Description | Exemple |
|---|---|---|
| Code | Le code résultat de la transaction.<br>0 : la transaction a été traitée avec succès<br>Autre : la transaction n’a pas réussi | `0` |
| Reference | La référence envoyée lors de la requête | `MLOPN5472458` |
| Provider_reference | La référence de la transaction de l’opérateur en cas de succès | `7KI81020PHS` |
| orderNumber | Le code de la transaction généré par FlexPay | `9bsTX7qXdpQe243815877848` |

---

## Exemple

### Requête

```json
{
  "merchant": "SCOPA",
  "type": "1",
  "phone": "243891234567",
  "reference": "MLOPN5472458",
  "amount": "100",
  "currency": "CDF",
  "callbackUrl": "https://abcd.efgh.cd"
}
```

### Réponse

```json
{
  "code": "0",
  "message": "Transaction envoyée avec succès.",
  "orderNumber": "9bsTX7qXdpQe243815877848"
}
```

### Résultat

```json
{
  "code": "0",
  "reference": "MLOPN5472452",
  "provider_reference": "7KI81020PHS",
  "orderNumber": "9bsTX7qXdpQe243815877848"
}
```