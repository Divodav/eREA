# 02 — User Journeys (Parcours Utilisateurs Complets)

> **Projet** : eREA Marketplace — Beauté & Soins à la demande  
> **Acteurs** : Client (eREA Client), Professionnel (eREA Pro), Administrateur (eREA Admin)  
> **Contexte** : Ville-Province de Kinshasa  
> **Dernière mise à jour** : Octobre 2026

---

## 1. Vue d'Ensemble & Machine à États d'une Commande

Une commande eREA suit un cycle de vie transactionnel strict, garanti par la base de données PostgreSQL (`public.orders`) et les Edge Functions :

```mermaid
stateDiagram-v2
    [*] --> pending: Client confirme le devis
    pending --> accepted: Pro accepte l'offre (30 s)
    pending --> cancelled: Expiration recherche (180 s) ou annulation client
    
    accepted --> in_progress: Pro arrive & démarre le soin
    accepted --> cancelled: Annulation Client ou Pro (Pénalité si > 3 min)
    
    in_progress --> completed: Pro clique sur "Terminer" (Commission 20 % débitée)
    in_progress --> cancelled: Incident critique / Support uniquement
    
    completed --> [*]: Règlement direct en espèces + Avis client
    cancelled --> [*]: Notification aux parties
```

---

## 2. Parcours Utilisateur Client

```text
[Découverte] ──► [Choix du Soin] ──► [Devis Verrouillé] ──► [Dispatching 180s]
                                                                    │
┌───────────────────────────────────────────────────────────────────┘
▼
[Pro Trouvé] ──► [Suivi Approche GPS] ──► [Soin en Cours] ──► [Règlement Espèces] ──► [Avis]
```

### 2.1. Étape par Étape

| Phase | Écran | Action du Client | Réponse du Système eREA | Données & Règles Métier |
| :--- | :--- | :--- | :--- | :--- |
| **1. Accueil & Sélection** | `C-01` | Sélectionne un univers (Coiffure homme, Nails, Make-up). | Charge la liste des prestations avec tarifs de référence en Francs Congolais (CDF). | Filtres par service et disponibilité. Section "Artisans actifs" alimentée par la RPC `get_active_pros`. |
| **2. Modalité & Localisation** | `C-03` / `C-04` | Choisit : **À domicile** (`pro_moves`) ou **Au salon** (`client_moves`). Indique l'adresse et le **repère visuel** (ex. : *« Rond-point Huileries, réf. Pharmacie du Peuple »*). | Géolocalisation GPS inversée, vérification que la position se situe dans les 24 communes de Kinshasa. | Position capturée avec précision. |
| **3. Calcul du Devis** | `C-05` | Clique sur *« Estimer le prix »*. | Appel de l'Edge Function `quote-order`. Calcul de l'itinéraire Google Routes. Génération du devis ferme. | Prix de base + Km ($2\,000\text{ CDF/km}$) + Majoration nuit éventuelle (+25 %). Devis verrouillé 2 minutes. |
| **4. Lancement de Recherche** | `C-06` | Clique sur *« Voir l'estimation »*. | La commande passe en `pending`. Recherche séquentielle des artisans Live les plus proches (rayon 8 km, solde $\ge 15\,000\text{ CDF}$). | Compte à rebours global de recherche : 180 secondes. Écran plein-écran avec carte + bottom sheet en 3 états. |
| **5. Mise en Relation** | `C-08` / `C-09` | Reçoit la notification push d'acceptation. | Statut `accepted`. Affichage de la fiche de l'artisan (photo, prénom, note moyenne, véhicule/marche). Déverrouillage de la position précise. | Bouton WhatsApp direct (`whatsapp://send`) pour coordonner l'approche. |
| **6. Suivi en Direct** | `C-10` | Suit l'approche de l'artisan sur la carte Google Maps. | Actualisation de la position de l'artisan via `order_locations.pro_lat/lng`. Notification sonore lorsque le pro clique *« Arrivé »*. | Synchronisation en temps réel (Supabase Realtime). |
| **6b. Messagerie in-app** | `C-Messages` | Envoie un message texte à l'artisan depuis l'onglet **Messages** (4ème onglet). | Message inséré dans `order_messages`. Notifié en temps réel via Supabase Realtime au destinataire. | RLS stricte : seuls le client et le pro de la commande peuvent lire/écrire. |
| **7. Prestation** | `C-11` | Accueille l'artisan, vérifie le matériel et profite du soin. | Statut `in_progress`. Chronomètre de durée de prestation actif. | Boutons de signalement d'urgence disponibles. |
| **8. Fin & Paiement** | `C-12` | Reçoit la notification de fin de service. | Affiche l'écran récapitulatif avec le montant exact à payer en espèces. | *« Remettez 21 500 CDF au prestataire »*. |
| **9. Avis & Évaluation** | `C-13` | Attribue une note de 1 à 5 étoiles, des badges (Ponctuel, Soigné, Propre) et un commentaire. | Insertion dans `public.reviews`. Mise à jour du score moyen du prestataire. | L'avis est publié sur le profil public du Pro. |

---

## 3. Parcours Utilisateur Professionnel (Pro)

```text
[Inscription KYC] ──► [Audit Admin 24-48h] ──► [Recharge Wallet Flexpaie] ──► [Bascule LIVE]
                                                                                   │
┌──────────────────────────────────────────────────────────────────────────────────┘
▼
[Alerte Offre 30s] ──► [Guidage GPS] ──► [Arrivé] ──► [Démarrer] ──► [Terminer] ──► [Commission -20%]
```

### 3.1. Étape par Étape

| Phase | Écran | Action du Professionnel | Réponse du Système eREA | Données & Règles Métier |
| :--- | :--- | :--- | :--- | :--- |
| **1. Enregistrement KYC** | `P-01` → `P-04` | Renseigne son profil, téléverse 3 pièces : Recto ID, Verso ID et Selfie de vérification faciale. | Stockage sécurisé dans le bucket privé `pro-documents`. Profil en statut `pending`. | Cartes d'électeur CENI, passeports ou permis acceptés. |
| **2. Validation du Compte** | `P-05` | Attend la validation de l'équipe de conformité. | Notification push : *« Félicitations, votre profil est validé ! »*. Statut bascule à `approved`. | SLA respecté : 24h à 48h ouvrables. |
| **3. Gestion du Wallet** | `P-15` → `P-18` | Consulte son solde de portefeuille. Si solde $< 15\,000\text{ CDF}$, clique sur *« Recharger mon Wallet »*. | Choix de l'opérateur (M-Pesa, Orange, Airtel, Afrimoney), montant (ex. 50 000 CDF). Push USSD sur le téléphone. Webhook Flexpaie crédite le solde. | Ledger immuable dans `wallet_transactions`. |
| **4. Passage en Disponibilité** | `P-06` | Active le bouton **Live** en haut de l'écran d'accueil. | Le système vérifie : profil approuvé + solde $\ge 15\,000\text{ CDF}$ + GPS actif. Statut `is_live = true`. | Envoi régulier d'un battement de cœur (`heartbeat_at`). |
| **5. Réception d'une Demande** | `P-09` | Sonnerie prioritaire retentit. Une pop-up plein écran présente la demande : Service, montant estimé, distance d'approche et commune (ex. : *Bandalungwa, 2,4 km*). | Compte à rebours de **30 secondes**. Si refus ou expiration, transmission automatique au candidat suivant sans pénalité. | Position exacte masquée (Location Fuzzing). |
| **6. Acceptation & Approche** | `P-10` | Clique sur *« Accepter la commande »*. | Verrouillage de la course. La position exacte et les repères du client sont déverrouillés. Lancement de Google Maps / Waze. | Statut de l'artisan bascule à `is_in_service = true`. |
| **7. Déroulement du Service** | `P-11` | Arrivé chez le client, clique sur *« Je suis arrivé »*, puis sur *« Démarrer le soin »*. | Notifications automatiques envoyées au client. Horodatages enregistrés (`arrived_at`, `started_at`). | Traçabilité intégrale pour éviter les contestations. |
| **8. Clôture & Commission** | `P-13` | Une fois le soin fini, clique sur *« Terminer la prestation »*. Encaisse le montant en espèces. | Déduction automatique de la commission (20 %) sur le Wallet Pro. Le Pro est libéré et repasse en mode « Live ». | Exemple : Course de 25 000 CDF ➔ 5 000 CDF débités du Wallet. |

---

## 4. Parcours Utilisateur Administrateur

### 4.1. Connexion Sécurisée & Authentification Forte
1. Accès via `https://admin.erea-app.com`.
2. Saisie identifiant et mot de passe ➔ Déclenchement du challenge **AAL2 MFA (TOTP)** obligatoire.
3. Rôle RBAC assigné automatiquement (`super_admin`, `support`, `finance`, `read_only`).

### 4.2. Validation des Pièces d'Artisans (Pipeline KYC)
```mermaid
flowchart LR
    Soumission["Dossier Pro soumis (P-04)"] --> FileAdmin["File d'attente Admin (A-09)"]
    FileAdmin --> Examen["Contrôle visuel (A-10)<br/>- 4 coins visibles<br/>- Texte lisible<br/>- Selfie concordant"]
    Examen -->|Conforme| Approuve["Approbation<br/>Notification Pro"]
    Examen -->|Non conforme| Rejet["Rejet motivé<br/>Notification avec motif explicite"]
```

### 4.3. Résolution d'un Litige (`disputes`)
1. Réception d'une alerte litige ouverte par un client ou un artisan (`A-12`).
2. Prise en charge par un agent : statut bascule en `in_progress`.
3. Consultation du dossier technique complet : horodatages réels, coordonnées GPS, photos de litige transmises.
4. Décision consignée dans le dossier (`A-13`) :
   - Ajustement financier du Wallet Pro (`admin_adjustment`) en cas d'erreur technique.
   - Ajustement de la note de confiance (`system_score`) si comportement fautif avéré.
   - Suspension du compte en cas de récidive ou manquement grave.

---

## 4b. Navigation Principale eREA Client (4 Onglets)

L'application eREA Client dispose de **4 onglets de navigation permanents** (barre de navigation en bas) :

| N° | Onglet | Page Flutter | Rôle |
| :--- | :--- | :--- | :--- |
| 1 | **Accueil** | `ClientHome` | Catalogue services, artisans actifs (`get_active_pros`), bandeau Express, "Comment ça marche". |
| 2 | **Réservations** | `HistoryPage` | Historique des commandes passées et en cours, statuts temps réel. |
| 3 | **Messages** | `MessagesPage` | Liste des commandes avec dernier message. Accès à `OrderChatPage` (messagerie bulles, Realtime `order_messages`). |
| 4 | **Profil** | `ProfilePage` | Paramètres compte, déconnexion, suppression compte. |

---

## 5. Chronologie Croisée d'une Prestation Nominale

```text
Temps   Client (eREA Client)               Serveur eREA / Supabase          Artisan Pro (eREA Pro)
───────────────────────────────────────────────────────────────────────────────────────────────────
T0      Valide son devis (21 500 CDF) ──►  order.status = 'pending'
                                           Cherche les pros Live
T+5s                                       Offre envoyée (Rank 1) ──────►   Sonnerie + Pop-up (30s)
T+15s                                                                       Clique sur "Accepter"
T+16s   Notif "Artisan trouvé" ◄─────────  order.status = 'accepted'   ◄──  Reçoit adresse exacte
T+2min  Suit la moto sur la carte          Enregistre les GPS interm.       Se déplace vers le client
T+12min Notif "Votre pro est arrivé" ◄───  orders.arrived_at = now()   ◄──  Clique sur "Arrivé"
T+13min S'installe                         orders.status = 'in_prog.'  ◄──  Clique sur "Démarrer"
T+45min Soin terminé                       orders.status = 'completed' ◄──  Clique sur "Terminer"
T+45s   Notif: "Réglez 21 500 CDF"         Wallet: -4 300 CDF (20%)
T+46min Remet les 21 500 CDF en espèces                                     Encaisse le cash
T+47min Note l'artisan 5 étoiles ───────►  Enregistre review               Libéré, redevient Live
```
