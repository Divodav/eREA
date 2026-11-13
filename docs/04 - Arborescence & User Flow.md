# 04 — Arborescence & User Flows

> **Projet** : eREA Marketplace — Beauté & Soins à la demande  
> **Composants** : Applications Flutter (Client & Pro), Console Web Admin, Portail Vitrine  
> **Dernière mise à jour** : Octobre 2026

---

## 1. Arborescence Globale des Applications (Sitemaps)

```text
                                ÉCOSYSTÈME eREA
                                       │
         ┌──────────────────┬──────────┴──────────┬──────────────────┐
         ▼                  ▼                     ▼                  ▼
    eREA Client          eREA Pro            eREA Admin           eREA Web
  (App Mobile)        (App Mobile)          (Console Web)      (Portail Vitrine)
         │                  │                     │                  │
   ├── S-01 Splash    ├── S-01 Splash       ├── A-01 Login     ├── Accueil
   ├── S-02 Onboard   ├── P-01 KYC Choix    ├── A-02 Shell     ├── Téléchargement
   ├── S-03 Login     ├── P-02 KYC Recto    ├── A-03 Dashboard ├── Services
   ├── S-04 Register  ├── P-03 KYC Verso    ├── A-04 Map Live  ├── Devenir Pro
   ├── S-08 Perms     ├── P-04 KYC Selfie   ├── A-05 Pros      ├── Contact/Support
   │                  ├── P-05 Attente      ├── A-09 KYC Audit ├── CGU & Mentions
   ├── [4 ONGLETS]    │                     ├── A-11 Commandes └── Confidentialité
   │  ├── Accueil     ├── [ONGLETS]         ├── A-12 Litiges
   │  │   ├── C-01    │  ├── Accueil (P-06) ├── A-14 Finance
   │  │   │   ├── ServiceDetailPage         ├── A-18 Avis
   │  │   │   │   └── RequestPage           ├── A-19 Settings
   │  │   │   │       └── SearchProMapPage  ├── A-20 Admins
   │  │   │   │           └── QuotePage     └── A-21 Audit
   │  │   │   └── SearchSalonMapPage
   │  │   ├── C-03    │  │   ├── P-08 Alert
   │  │   └── C-10    │  │   ├── P-10 Nav
   │  ├── Réservations│  │   └── P-13 Done
   │  │   └── HistoryPage  ├── Wallet (P-15)
   │  ├── Messages    │  │   └── P-16 Rechar
   │  │   ├── MessagesPage ├── Historique (P-19)
   │  │   └── OrderChatPage└── Profil (P-21)
   │  └── Profil      │      └── P-23 Salon
   │      └── C-18    │
   └── S-13 Litiges   └── S-13 Litiges
```

---

## 2. Diagrammes de Flux Détaillés (User Flows)

### 2.1. User Flow 1 : Inscription & Processus de Validation KYC Artisan

```mermaid
flowchart TD
    Start["Installation de l'app eREA Pro"] --> Splash["S-01 Splash & S-02 Onboarding"]
    Splash --> Login["S-03 / S-04 Inscription Téléphone (+243)"]
    Login --> KYC_Intro["P-01 : Choix de la pièce d'identité"]
    
    KYC_Intro --> Cam_Recto["P-02 : Prise de vue Recto"]
    Cam_Recto --> Cam_Verso["P-03 : Prise de vue Verso"]
    Cam_Verso --> Cam_Selfie["P-04 : Prise de vue Selfie de contrôle"]
    
    Cam_Selfie --> Upload["Téléversement chiffré dans bucket privé"]
    Upload --> Waiting["P-05 : Écran d'attente (SLA 24-48h)"]
    
    Waiting --> Admin_Review{"Examen par un agent Admin (A-10)"}
    Admin_Review -- "Pièces floues / Non conformes" --> Reject["Rejet avec motif notifié"]
    Reject --> Cam_Recto
    
    Admin_Review -- "Documents validés" --> Approved["Profil Approuvé !"]
    Approved --> Pro_Home["P-06 : Accueil Pro débloqué"]
```

---

### 2.2. User Flow 2 : Réservation de Soin & Algorithme de Dispatching Séquentiel

```mermaid
sequenceDiagram
    autonumber
    actor Client as Client (eREA Client)
    participant Edge as Edge Function (quote-order)
    participant DB as Base de Données (PostgreSQL)
    actor Pro as Pro (eREA Pro)

    Client->>Edge: Demande d'estimation (Service, Localisation, Repère)
    Edge->>Edge: Calcule distance via Google Routes API
    Edge-->>Client: Devis ferme en CDF (Verrouillé 2 minutes)
    
    Client->>DB: Clique sur "Confirmer" (confirm_order)
    DB->>DB: Commande en status 'pending' (Recherche 180s)
    
    loop Pour chaque Pro Live éligible (Rayon ≤ 8 km, Solde ≥ 15 000 CDF)
        DB->>Pro: Envoi notification push d'offre (dispatch_offers)
        Note over Pro: Écran P-09 : Sonnerie + Décompte 30s
        alt Le Pro accepte dans les 30s
            Pro->>DB: respond_offer(offer_id, accept=true)
            DB->>DB: Commande status 'accepted'
            DB->>Client: Déverrouille la fiche Pro & le suivi GPS
            Note over Client,Pro: Fin du dispatch, début de l'approche
        else Le Pro refuse ou temps écoulé (> 30s)
            Pro->>DB: respond_offer(offer_id, accept=false)
            DB->>DB: Offre marquée 'expired' ou 'declined'
            Note over DB: L'algorithme passe au candidat suivant
        end
    end
```

---

### 2.3. User Flow 3 : Rechargement de Portefeuille Pro via Flexpaie (Mobile Money)

```mermaid
flowchart TD
    Pro_Wallet["P-15 : Consultation du solde Wallet Pro"] --> Click_Recharge["P-16 : Clique sur 'Recharger'"]
    Click_Recharge --> Choose_Amount["Choix du montant (20k, 50k, 100k CDF)"]
    Choose_Amount --> Choose_Op["Choix de l'opérateur (M-Pesa, Orange, Airtel, Afrimoney)"]
    
    Choose_Op --> Call_Flexpay["Edge Function : flexpaie-pay"]
    Call_Flexpay --> USSD_Push["Notification USSD / Push envoyée sur le mobile"]
    USSD_Push --> Pin_Entry["L'artisan saisit son code secret Mobile Money"]
    
    Pin_Entry --> Callback{"Paiement validé par l'opérateur ?"}
    Callback -- Oui --> Webhook["flexpaie-webhook reçoit le code '0'"]
    Webhook --> Credit_Wallet["Crédit automatique du Wallet Pro<br/>Inscription dans wallet_transactions"]
    Credit_Wallet --> Pro_Success["P-18 : Notification de succès & solde mis à jour"]
    
    Callback -- Échec / Annulé --> Fail["Notification d'échec / Solde inchangé"]
```

---

### 2.4. User Flow 4 : Annulation de Commande & Gestion des Pénalités

```mermaid
flowchart TD
    Order_Accepted["Commande acceptée (order_status = 'accepted')"] --> Cancel_Click["L'une des parties clique sur 'Annuler'"]
    Cancel_Click --> Who{"Qui annule ?"}
    
    Who -- Client --> Client_Check{"Annulation < 3 minutes après acceptation ?"}
    Client_Check -- Oui --> Free_Client_Cancel["Annulation gratuite sans pénalité"]
    Client_Check -- Non --> Warn_Client["Avertissement : artisan déjà en route"]
    Warn_Client --> Free_Client_Cancel
    
    Who -- Professionnel --> Pro_Check{"Annulation < 3 minutes (Délai de grâce) ?"}
    Pro_Check -- Oui --> Grace_Pro_Cancel["Annulation acceptée sans frais<br/>Commande réaffectée à un autre pro"]
    Pro_Check -- Non --> Abusive_Pro_Cancel["Annulation abusive avérée"]
    
    Abusive_Pro_Cancel --> Apply_Penalty["1. Débit de 4 000 CDF sur le Wallet Pro<br/>2. Perte de 5 points sur le score système<br/>3. Notification explicite à l'artisan"]
```

---

### 2.5. User Flow 5 : Ouverture & Résolution de Litige (`disputes`)

```mermaid
flowchart LR
    Incident["Incident lors d'une prestation"] --> Open_Dispute["Client ou Pro ouvre un litige (S-13)"]
    Open_Dispute --> Input_Data["Motif + Description détaillée + Photos"]
    Input_Data --> DB_Dispute["Insertion public.disputes (status = 'open')"]
    
    DB_Dispute --> Admin_Console["Notification sur eREA Admin (A-12)"]
    Admin_Console --> In_Progress["Prise en charge par un agent (status = 'in_progress')"]
    
    In_Progress --> Investigation["Audit horodatages, positions GPS et échanges"]
    Investigation --> Resolution{"Arbitrage de l'agent"}
    
    Resolution -- Rejeté --> Closed_Reject["Clôture 'rejected' avec motivation"]
    Resolution -- Favorable --> Closed_Resolve["Clôture 'resolved' :<br/>- Ajustement Wallet Pro<br/>- Ou sanction de réputation"]
```
