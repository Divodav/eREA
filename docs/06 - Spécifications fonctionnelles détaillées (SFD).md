# 06 — Spécifications Fonctionnelles Détaillées (SFD)

> **Projet** : eREA Marketplace — Beauté & Soins à la demande  
> **Composants** : Moteur de calcul, Algorithme de dispatching, Passerelle de paiement, Système de réputation  
> **Dernière mise à jour** : Octobre 2026

---

## 1. Algorithme d'Estimation Tarifaire Dynamique

### 1.1. Formule Contractuelle
Le montant total d'une prestation $P_{total}$ affiché et verrouillé sur le devis est calculé selon la formule mathématique suivante :

$$P_{total} = P_{base} + \left( D \times T_{km} \right) + S_{nuit}$$

Avec :
- $P_{base}$ : Prix de base de la prestation fixé dans le catalogue pour le service choisi (ex. : $15\,000\text{ CDF}$ pour une coupe dégradé homme + barbe).
- $D$ : Distance routière réelle en kilomètres calculée par l'API **Google Routes / Distance Matrix** entre la position actuelle du Pro et le domicile du Client. Si la modalité choisie est **Au salon (`client_moves`)**, $D = 0$.
- $T_{km}$ : Tarif kilométrique fixé dans `public.app_settings` (**$2\,000\text{ CDF / km}$**).
- $S_{nuit}$ : Majoration nocturne forfaitaire appliquée si la commande est initiée entre **22h00 et 06h00** (heure de Kinshasa / UTC+1) :
  $$S_{nuit} = (D \times T_{km}) \times (M_{nuit} - 1)$$
  avec $M_{nuit} = 1{,}25$ (+25 % sur la composante transport).

> [!NOTE]
> **Nomenclature canonique des champs financiers** — Dans la base de données (`order_quotes`, `orders`) et dans l'Edge Function `quote-order`, le champ des frais kilométriques s'appelle **`travel_price`** (pas `travel_fee`). Toute référence à `travel_fee` dans le code Flutter doit être considérée comme un alias de compatibilité.

### 1.2. Règles de Verrouillage du Devis (`order_quotes`)
- **Durée de validité** : Le devis généré expire après **120 secondes (2 minutes)**.
- **Inviolabilité** : Le montant $P_{total}$ validé par le client lie contractuellement l'artisan qui accepte la mission. Aucun supplément ne peut être exigé sur place.
- **Règle de conversion monétaire** : Les montants en Francs Congolais (CDF) sont obligatoirement arrondis à l'unité (aucun centime).

---

## 2. Moteur de Dispatching Géospatial & Appariement

### 2.1. Critères d'Éligibilité des Artisans
Pour qu'un artisan reçoive une offre de commande, son profil doit satisfaire l'intégralité des 7 conditions suivantes dans la base de données :
1. `is_live = true` : L'artisan a activé sa disponibilité.
2. `is_in_service = false` : L'artisan n'est pas déjà en cours de mission ou de trajet.
3. `verification_status = 'approved'` : Son dossier KYC a été validé par un administrateur.
4. `is_suspended = false` et `deleted_at IS NULL` : Le compte est actif et en règle.
5. `heartbeat_at >= now() - interval '120 seconds'` : L'application mobile a émis un signal de présence GPS dans les 2 dernières minutes.
6. `wallet_accounts.balance >= 15 000 CDF` : Le solde de son portefeuille est supérieur ou égal au solde minimum de garantie (`minimum_cdf`).
7. `ST_DWithin(location, client_point, 8000)` : La position géographique du Pro se situe dans un rayon maximal de **8,0 km** du client (PostGIS).

### 2.2. Sélection et Classement des Candidats
L'Edge Function sélectionne au maximum les **6 meilleurs prestataires éligibles**, classés par :
1. Distance géographique croissante (`location <-> client_geom`).
2. Note algorithmique de réputation décroissante (`system_score DESC`).

### 2.3. Séquence de Présentation des Offres (Cascade 30 secondes)
Le système n'arrose pas tous les prestataires en simultané (pour éviter les courses perdues au clic). Il contacte les candidats **un par un séquentiellement** :

```text
Candidat 1 (le plus proche) ──► Notifié (30s pour répondre)
      │
      ├─ Accepte ──► Commande verrouillée, fin de la recherche.
      └─ Refuse ou 30s écoulées ──► Passe au Candidat 2 (30s)
            │
            ├─ Accepte ──► Commande verrouillée.
            └─ Refuse ou 30s écoulées ──► Passe au Candidat 3 ...
```

- **Durée totale maximale de la recherche** : **180 secondes (3 minutes)**.
- **Cas d'échec** : Si aucun pro n'a accepté à l'issue des 180s, la commande passe automatiquement en statut `cancelled` avec le motif *« Aucun prestataire disponible »* et notification au client.

---

## 3. Gestion du Portefeuille Pro & Passerelle Flexpaie

### 3.1. Règle du Solde Minimum de Garantie
- Le passage en mode **Live** est conditionné à l'inégalité stricte :
  $$\text{Solde\_Wallet} \ge 15\,000\text{ CDF}$$
- Dès que le solde passe sous ce seuil (par prélèvement de commission ou pénalité), l'artisan bascule immédiatement en statut indisponible et reçoit une invitation à recharger son compte.

### 3.2. Prélèvement de la Commission Marketplace (20 %)
- À l'instant où l'artisan clique sur le bouton **« Terminer la prestation »** (`progress_order('complete')`) :
  $$\text{Commission} = P_{total} \times 0{,}20$$
- Cette somme est immédiatement débitée du portefeuille via une transaction PostgreSQL atomique (`SELECT ... FOR UPDATE`), avec inscription immuable dans `public.wallet_transactions`.
- En cas de solde insuffisant après débit, le solde devient négatif et le compte est bloqué jusqu'à régularisation.

### 3.3. Protocole de Recharge Flexpaie
1. L'artisan choisit un pack de recharge (20 000, 50 000 ou 100 000 CDF).
2. L'Edge Function `process-recharge` contacte l'API Flexpaie (`/paymentService`) avec le token Bearer sécurisé.
3. Un push USSD est envoyé sur la carte SIM de l'artisan (M-Pesa, Orange, Airtel, Afrimoney).
4. Dès validation du code secret PIN, le webhook `flexpaie-webhook` reçoit la confirmation :
   - Vérification de l'idempotence (`idempotency_key`).
   - Crédit du compte Pro.
   - Envoi d'une notification push confirmant le nouveau solde disponible.

---

## 4. Politique d'Annulation & Pénalités

| Scénario | Auteur | Délai après acceptation | Impact Financier | Impact Réputation |
| :--- | :--- | :--- | :--- | :--- |
| **Recherche en cours** | Client | Avant acceptation | Aucun frais | Aucun |
| **Délai de grâce** | Client ou Pro | $\le 180\text{ secondes}$ (3 min) | Aucun frais | Aucun impact |
| **Annulation Client tardive** | Client | $> 180\text{ secondes}$ | Gratuit (pour le MVP) | Baisse de priorité si récurrent |
| **Annulation Pro tardive / abusive** | Professionnel | $> 180\text{ secondes}$ | **Débit forfaitaire de $4\,000\text{ CDF}$** sur son Wallet | **Perte de 5 points** sur `system_score` |
| **Force Majeure documentée** | Pro | Quel que soit le délai | Annulation de la pénalité après audit support | Rétablissement de la note |

---

## 5. Protection de la Vie Privée (Location Fuzzing)

Pour garantir la sécurité des clients à leur domicile :
- **Avant acceptation formelle par un artisan** : L'artisan ne reçoit jamais la latitude et la longitude exactes du client, ni son numéro de téléphone, ni ses repères privés.
- **Coordonnées indicatives transmises** : Les coordonnées sont tronquées à deux décimales (précision d'environ 1 km) ou associées au barycentre de la commune déclarée (rayon d'incertitude de 300 à 500 mètres).
- **Déverrouillage post-acceptation** : Seul l'artisan ayant accepté l'offre reçoit l'adresse complète et les coordonnées GPS exactes pour lancer son application de navigation (Google Maps ou Waze).
