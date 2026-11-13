# 01 — Cahier des Charges & Product Requirements Document (PRD)

> **Projet** : eREA Marketplace — Beauté & Soins à la demande  
> **Plateforme officielle** : `https://erea-app.com`  
> **Console Admin** : `https://admin.erea-app.com`  
> **Zone de lancement pilote** : Ville-Province de Kinshasa (24 communes, RDC)  
> **Version** : 1.0 (préparation de publication)  
> **Dernière mise à jour** : Octobre 2026

---

## 1. Vision Produit & Contexte de Marché

### 1.1. Contexte à Kinshasa
À Kinshasa (plus de 17 millions d'habitants), les services de soins personnels et d'esthétique (coiffure masculine, onglerie/manucure, maquillage professionnel) représentent un secteur économique dynamique mais confronté à plusieurs frictions majeures :
1. **Opacité tarifaire et négociation permanente** : Absence de grille tarifaire publique, entraînant des contestations fréquentes sur le prix final de la prestation.
2. **Déficit de confiance et sécurité à domicile** : Réticence des clients à faire entrer chez eux des artisans non identifiés formellement, et insécurité pour les prestataires se rendant dans des quartiers mal éclairés ou enclavés.
3. **Imprécision géographique urbaine** : À Kinshasa, la numérotation des parcelles est souvent inexistante ou désuète. Les déplacements reposent sur des repères locaux (*« Arrêt pharmacie, en face de la station »*).
4. **Instabilité des moyens de paiement** : Prédominance des espèces combinée à l'essor massif du Mobile Money (M-Pesa, Orange Money, Airtel Money, Afrimoney), imposant un modèle de règlement direct avec commissionnement prélevé à la source sur portefeuille virtuel.

### 1.2. La Solution eREA
**eREA** est l'écosystème numérique qui digitalise, sécurise et formalise la mise en relation géolocalisée immédiate entre clients et artisans de la beauté à Kinshasa.

```text
┌─────────────────┐       ┌─────────────────┐       ┌─────────────────┐
│   eREA Client   │       │     eREA Pro    │       │    eREA Admin   │
│ (App mobile     │◄─────►│ (App mobile     │◄─────►│ (Console Web    │
│  Flutter)       │       │  Flutter)       │       │  React 18)      │
└────────┬────────┘       └────────┬────────┘       └────────┬────────┘
         │                         │                         │
         └────────────────► Supabase Backend ◄───────────────┘
                            (PostgreSQL, PostGIS, Edge Functions)
```

---

## 2. Personas Cibles

### Persona 1 : Le Client (« Eric », 28 ans, Cadre ou Étudiant à la Gombe / Lingwala)
- **Besoin** : Obtenir une coupe soignée ou une barbe taillée en urgence avant un événement ou à domicile après sa journée de travail.
- **Attentes** : Connaître le prix exact à l'avance en Francs Congolais (CDF), voir l'artisan arriver sur une carte, payer le montant exact en espèces sans surprise.
- **Frustrations évitées** : Perdre 2 heures dans les embouteillages pour aller au salon, artisan en retard ou introuvable.

### Persona 2 : La Cliente (« Sarah », 32 ans, Entrepreneure à Ngaliema)
- **Besoin** : Réserver une manucure semi-permanente et un maquillage soirée à domicile.
- **Attentes** : Profil vérifié (KYC), hygiène certifiée, possibilité de commander de nuit avec tarif transparent.
- **Sécurité** : Sa localisation exacte n'est pas divulguée à tout le quartier avant qu'un pro de confiance accepte la commande.

### Persona 3 : Le Professionnel (« Yannick », 26 ans, Barbier indépendant à Bandalungwa)
- **Besoin** : Compléter son carnet de rendez-vous et augmenter ses revenus quotidiens sans dépendre uniquement des clients de passage.
- **Attentes** : Recevoir des demandes proches (< 5 km), recharger son Wallet facilement via M-Pesa / Orange Money, être protégé contre les annulations abusives.

### Persona 4 : L'Opérateur / Superviseur Admin (« Chantal », Support eREA)
- **Besoin** : Valider les pièces d'identité KYC sous 24h à 48h, arbitrer les litiges avec traçabilité complète et surveiller la carte live des courses.

---

## 3. Périmètre Fonctionnel (MVP / V1)

L'écosystème eREA se compose de 4 applications complémentaires :

| Module | Stack Technique | Utilisateurs | Périmètre clé |
| :--- | :--- | :--- | :--- |
| **eREA Client** | Flutter (Android / iOS) | Grand public | Recherche de service, devis dynamique verrouillé, dispatch instantané, suivi GPS en direct, notation. |
| **eREA Pro** | Flutter (Android / iOS) | Artisans vérifiés | Inscription KYC, bascule Live/Hors-ligne (conditionnée au solde minimum), alertes de commande à 30 s, guidage, Wallet & recharges Flexpaie. |
| **eREA Admin** | React 18, Vite, Tailwind | Équipe opérations | Dashboard KPIs live, validation des artisans (KYC), arbitrage des litiges, audit financier, gestion des rôles RBAC (AAL2 TOTP). |
| **eREA Web** | React, Vite, Tailwind | Public / Pros | Portail vitrine (`erea-app.com`), téléchargement des applications, présentation des services, mentions légales et contact. |

---

## 4. Modèle Économique & Flux Financiers

```mermaid
flowchart TD
    Client["Client eREA"] -- "1. Montant total de la course (Espèces ou Mobile Money direct)" --> Pro["Professionnel Pro"]
    Pro -- "2. Recharge du Wallet Pro (Mobile Money)" --> Flexpaie["Passerelle Flexpaie"]
    Flexpaie -- "3. Webhook de validation" --> Wallet["Wallet Électronique eREA"]
    Wallet -- "4. Prélèvement automatique de la commission (20 %)" --> Platform["Compte eREA Platform"]
```

### 4.1. Principes Financiers
1. **Paiement de la course** : Réglé directement de la main à la main (espèces) par le Client au Prestataire à l'achèvement de la prestation.
2. **Commission eREA** : Fixée à **20 %** du montant total de la course (base + transport + majoration nocturne). Débitée automatiquement du Wallet Pro.
3. **Wallet Prépayé Pro** : L'artisan maintient un solde créditeur. Pour activer le statut « Live » et recevoir des courses, son solde doit être $\ge 15\,000\text{ CDF}$.
4. **Recharges Flexpaie** : Intégration des opérateurs RDC (Vodacom M-Pesa, Orange Money, Airtel Money, Afrimoney). Paliers suggérés : 20 000 CDF, 50 000 CDF, 100 000 CDF.

---

## 5. Spécificités & Réalités Opérationnelles à Kinshasa

1. **Les 24 Communes Officielles** : Découpage territorial strict (Gombe, Ngaliema, Bandalungwa, Limete, Lemba, Matete, Kasa-Vubu, etc.).
2. **Repères Visuels Obligatoires** : Chaque demande requiert une adresse textuelle et un champ *« Repère notable »* (ex. : *« Croisement Av. Kasa-Vubu et Av. De la Paix, réf. Église Sainte-Anne »*).
3. **Protection de la Vie Privée (Location Fuzzing)** : La position du client est floutée dans un cercle de 300 à 500 mètres tant que l'artisan n'a pas formellement accepté la commande.
4. **Majoration Nocturne (22h00 – 06h00)** : Majoration de **+25 %** appliquée sur les frais kilométriques de transport pour compenser les risques et coûts de déplacement nocturne.
5. **Rayon de Dispatch Restreint (8 km max)** : Compte tenu de la congestion routière kinoise, la recherche est plafonnée à 8 km pour éviter des temps d'approche supérieurs à 45 minutes.

---

## 6. Métriques Clés de Succès (KPIs)

- **North Star Metric** : Nombre de prestations complétées avec succès par semaine à Kinshasa.
- **Taux d'acceptation de l'offre** : Pourcentage d'offres acceptées par un Pro dans le délai de 30 secondes (cible $\ge 85\,\%$).
- **Temps moyen d'approche Pro** : Délai entre l'acceptation de l'ordre et le clic « Arrivé sur site » (cible $\le 25\text{ min}$).
- **Score moyen de satisfaction** : Note moyenne attribuée par les clients (cible $\ge 4{,}6 / 5$).
- **Taux de rétention Pro hebdomadaire** : Nombre d'artisans restant actifs « Live » d'une semaine sur l'autre (cible $\ge 75\,\%$).
