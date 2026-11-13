# 03 — User Stories & Backlog Produit

> **Projet** : eREA Marketplace — Beauté & Soins à la demande  
> **Méthodologie** : Agile / Scrum  
> **Priorisation** : MoSCoW (Must, Should, Could, Won't)  
> **Dernière mise à jour** : Octobre 2026

---

## 1. Vue d'Ensemble des Épopées (Epics)

| Epic ID | Intitulé de l'Épopée | Périmètre Applicatif | Priorité V1 |
| :--- | :--- | :--- | :--- |
| **EP-01** | Authentification, Profils & Vérification KYC | Client, Pro, Supabase Auth | **Must** |
| **EP-02** | Catalogue, Géolocalisation & Devis Dynamique | Client, Google Routes, Edge Functions | **Must** |
| **EP-03** | Moteur de Dispatching Algorithmique & Alertes 30s | Client, Pro, Edge Functions, FCM | **Must** |
| **EP-04** | Exécution de Course, Guidage GPS & Statuts | Client, Pro, Google Maps SDK | **Must** |
| **EP-05** | Portefeuille Pro, Passerelle Flexpaie & Commissions | Pro, Edge Functions, Flexpaie API | **Must** |
| **EP-06** | Évaluations, Avis & Réputation | Client, Pro, Base de données | **Must** |
| **EP-07** | Gestion des Litiges, Annulations & Pénalités | Client, Pro, Admin | **Must** |
| **EP-08** | Console d'Administration, Rôles RBAC & Audit | Admin (Web React) | **Must** |
| **EP-09** | Réservations Programmées à l'Avance | Client, Pro | *Should (V1.1)* |
| **EP-10** | Gestion Multi-Chaises pour Salons Partenaires | Pro, Admin | *Could (V1.2)* |

---

## 2. Spécification Détaillée des User Stories (Critères d'Acceptation)

---

### Epic 1 : Authentification & Vérification KYC

#### US-01 : Connexion et Inscription Téléphone Client & Pro (Must)
- **En tant que** : Utilisateur (Client ou Artisan Pro),
- **Je veux** : M'inscrire ou me connecter avec mon numéro de téléphone (+243) ou mon compte Google/Apple,
- **Afin de** : Créer rapidement mon espace sécurisé sans friction.
- **Critères d'acceptation (Gherkin)** :
  ```gherkin
  Given un utilisateur ouvrant l'écran de connexion (S-03)
  When il saisit un numéro congolais valide au format +243XXXXXXXXX
  Then le système autorise l'envoi du code de vérification ou valide l'authentification
  And un profil correspondant est instancié dans public.profiles avec le rôle adéquat
  ```

#### US-02 : Soumission des Pièces d'Identité KYC Artisan (Must)
- **En tant que** : Professionnel de la beauté (Pro),
- **Je veux** : Téléverser la photo de ma pièce d'identité (recto/verso) et un selfie instantané,
- **Afin de** : Faire certifier mon profil et pouvoir proposer mes services à domicile.
- **Critères d'acceptation (Gherkin)** :
  ```gherkin
  Given un pro en cours d'onboarding (P-01 à P-04)
  When il téléverse 3 photos (recto, verso de sa carte d'électeur/passeport, selfie de contrôle)
  Then les fichiers sont stockés dans le compartiment chiffré pro-documents
  And son profil passe en verification_status = 'pending'
  And une notification informe le pro d'un délai d'examen de 24 à 48 heures ouvrables
  ```

---

### Epic 2 : Géolocalisation & Calcul de Devis Dynamique

#### US-03 : Saisie d'Adresse avec Repère Local à Kinshasa (Must)
- **En tant que** : Client passant une commande à domicile,
- **Je veux** : Renseigner ma commune, mon adresse et un repère visuel connu,
- **Afin que** : L'artisan puisse trouver mon domicile sans se perdre dans Kinshasa.
- **Critères d'acceptation (Gherkin)** :
  ```gherkin
  Given un client sur l'écran de choix d'adresse (C-04)
  When il indique son repère visuel (longueur entre 3 et 500 caractères)
  Then le formulaire valide la saisie et transmet le repère à l'algorithme de dispatch
  ```

#### US-04 : Calcul de Devis avec Google Routes et Majoration Nuit (Must)
- **En tant que** : Client commandant une prestation,
- **Je veux** : Obtenir un prix garanti avant de valider la commande,
- **Afin de** : Connaître le montant exact à préparer en Francs Congolais.
- **Critères d'acceptation (Gherkin)** :
  ```gherkin
  Given un client choisissant une option à domicile (C-05)
  When l'Edge Function quote-order est appelée
  Then la distance routière exacte est calculée via Google Routes API
  And le prix total est calculé : P_base + (Distance * 2000 CDF)
  And si l'heure locale est comprise entre 22h00 et 06h00, une majoration de 25 % s'applique au transport
  And le devis est verrouillé pendant 120 secondes avec sa décomposition claire
  ```

---

### Epic 3 : Moteur de Dispatch & Alertes Temps Réel

#### US-05 : Alerte d'Offre de Prestation avec Décompte 30s (Must)
- **En tant que** : Professionnel en mode « Live »,
- **Je veux** : Recevoir une alerte sonore et visuelle dès qu'une prestation proche est disponible,
- **Afin de** : L'accepter rapidement ou la laisser au confrère suivant.
- **Critères d'acceptation (Gherkin)** :
  ```gherkin
  Given un pro disponible (is_live=true, solde >= 15 000 CDF)
  When l'algorithme lui attribue une commande
  Then l'écran P-09 s'ouvre avec vibration et sonnerie prioritaire
  And un compte à rebours de 30 secondes s'enclenche
  And la position exacte du client est masquée (Location Fuzzing indicatif)
  And si le pro n'accepte pas dans les 30s, l'offre expire sans pénalité et passe au pro suivant
  ```

---

### Epic 4 : Exécution de Course & Suivi en Direct

#### US-06 : Suivi de l'Approche de l'Artisan sur Carte (Must)
- **En tant que** : Client attendant son prestataire,
- **Je veux** : Visualiser son déplacement sur la carte en temps réel,
- **Afin de** : Savoir précisément quand l'accueillir à ma porte.
- **Critères d'acceptation (Gherkin)** :
  ```gherkin
  Given une commande acceptée (order_status = 'accepted')
  When l'application eREA Client affiche l'écran C-10
  Then la carte Google Maps affiche la position du pro mise à jour en temps réel
  And un bouton permet d'ouvrir une discussion WhatsApp directe avec le pro
  And une alerte notifie le client dès que le pro clique sur "Je suis arrivé"
  ```

#### US-07 : Clôture de Service et Prélèvement de Commission (Must)
- **En tant que** : Professionnel ayant terminé le soin,
- **Je veux** : Valider la fin de la prestation en un clic,
- **Afin d'** : Encaisser mon paiement en espèces et libérer mon statut pour une autre commande.
- **Critères d'acceptation (Gherkin)** :
  ```gherkin
  Given une commande en cours (order_status = 'in_progress')
  When le pro clique sur "Terminer la prestation" (P-13)
  Then le statut de la commande passe à 'completed'
  And la commission de 20 % est déduite immédiatement de son Wallet Pro
  And le client reçoit la notification affichant le montant exact en espèces à régler
  And le statut de l'artisan repasse à 'is_live = true'
  ```

---

### Epic 5 : Portefeuille Pro & Passerelle Flexpaie

#### US-08 : Rechargement de Wallet par Mobile Money RDC (Must)
- **En tant que** : Professionnel dont le solde est proche du seuil minimum (15 000 CDF),
- **Je veux** : Recharger mon Wallet avec M-Pesa, Orange Money, Airtel Money ou Afrimoney,
- **Afin de** : Pouvoir rester disponible en mode « Live » et recevoir des courses.
- **Critères d'acceptation (Gherkin)** :
  ```gherkin
  Given un pro sur l'écran P-16 avec un numéro 243XXXXXXXXX
  When il initie une recharge de 50 000 CDF via son opérateur
  Then la passerelle Flexpaie envoie un push USSD sur son téléphone
  And dès que le code PIN est validé par le pro, le webhook Supabase crédite le compte
  And une ligne immuable est consignée dans wallet_transactions
  ```

---

### Epic 6 : Évaluations & Modération

#### US-09 : Notation et Évaluation Post-Prestation (Must)
- **En tant que** : Client ayant bénéficié d'une prestation,
- **Je veux** : Noter la qualité du travail de 1 à 5 étoiles et laisser un commentaire,
- **Afin d'** : Aider la communauté et valoriser les meilleurs artisans.
- **Critères d'acceptation (Gherkin)** :
  ```gherkin
  Given une commande complétée
  When le client soumet son avis sur C-13
  Then la note est immédiatement associée au pro
  And le score moyen affiché sur le profil public est recalculé
  ```

---

### Epic 6b : Messagerie Temps Réel sur Commande

#### US-12 : Messagerie In-App Client ↔ Pro (Must — implémenté V1)
- **En tant que** : Client ou Professionnel avec une commande en cours,
- **Je veux** : Envoyer et recevoir des messages texte directement dans l'application,
- **Afin de** : Coordonner l'approche et partager des informations sans quitter eREA.
- **Critères d'acceptation (Gherkin)** :
  ```gherkin
  Given une commande active (order_status in ['accepted', 'in_progress'])
  When le client ou le pro envoie un message depuis l'onglet "Messages" ou OrderChatPage
  Then le message est inséré dans public.order_messages avec sender_id, order_id, body et created_at
  And le destinataire reçoit le message en temps réel via Supabase Realtime
  And seuls le client et le pro de la commande peuvent lire/écrire (RLS stricte)
  ```
- **Implémentation** :
  - Table : `public.order_messages` (migration `20261029120000`)
  - Pages Flutter : `MessagesPage` (liste des commandes avec dernier message) + `OrderChatPage` (bulles de chat)
  - Navigation : **4ème onglet** "Messages" de la barre de navigation Client

---

### Epic 7 : Gestion des Litiges & Annulations

#### US-10 : Annulation avec Délai de Grâce et Pénalité Pro (Must)
- **En tant que** : Plateforme eREA,
- **Je veux** : Sanctionner les annulations tardives injustifiées des artisans tout en autorisant une annulation rapide,
- **Afin de** : Décourager la mauvaise foi et fiabiliser les réservations.
- **Critères d'acceptation (Gherkin)** :
  ```gherkin
  Given une commande acceptée par un pro
  When le pro annule dans les 3 minutes (délai de grâce)
  Then aucune pénalité n'est débitée et la commande est réattribuée
  When le pro annule après 3 minutes sans motif de force majeure
  Then une pénalité de 4 000 CDF est débitée de son Wallet
  And son score algorithmique perd 5 points
  ```

---

### Epic 8 : Console d'Administration & Pilotage

#### US-11 : Audit des Pièces KYC et Approbation Admin (Must)
- **En tant que** : Agent de conformité sur eREA Admin,
- **Je veux** : Visualiser les documents d'identité avec zoom sécurisé et décider de leur validation,
- **Afin de** : Garantir la probité des artisans admis sur la plateforme.
- **Critères d'acceptation (Gherkin)** :
  ```gherkin
  Given un agent admin authentifié avec AAL2 MFA (A-09 / A-10)
  When il consulte les pièces d'un pro
  Then les images sont chargées via des URL signées temporaires de 120 secondes
  And en cas de rejet, la saisie d'un motif clair est obligatoire
  And toute action est consignée dans admin_audit_log
  ```

---

## 3. Backlog Produit Priorisé pour la Production (Jalons)

```text
Sprint 1-2 (Phase 0) : Comptes, CGU/Mentions, Grille tarifaire en CDF, Domaine erea-app.com, Organisation Support.
Sprint 3-4 (Phase 1) : Clés Google Maps Android / Routes, Push FCM, Intégration Sandbox Flexpaie, Authentification Google.
Sprint 5-6 (Phase 2) : Durcissement RLS, Migration schéma Staging, Tests automatisés CI/CD, Observabilité des Edge Functions.
Sprint 7-8 (Phase 3) : Recette réelle terrain Kinshasa (Courses réelles à Gombe / Bandal / Ngaliema, Recharges réelles).
Sprint 9-10 (Phase 4) : Déploiement Bêta fermée Play Console (Pilotes Pros & Salons partenaires).
Sprint 11-12 (Phase 5) : Lancement commercial public, Campagne marketing et Hypercare opérationnel.
```
