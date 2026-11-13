# 05 — Wireframes & Maquettes UI-UX

> **Projet** : eREA Marketplace — Beauté & Soins à la demande  
> **Composants** : Applications Flutter (Client & Pro), Console Web Admin (React 18)  
> **Conventions** : Filaire textuel ASCII standardisé, spécification des zones tactiles et états  
> **Dernière mise à jour** : Octobre 2026

---

## 1. Conventions de Représentation Visuelle

| Symbole | Composant / Zone d'interaction | Règle d'intégration UI |
| :--- | :--- | :--- |
| `[ Bouton ]` | Bouton principal (CTA) ou secondaire | Hauteur tactile minimale de **48 dp**, fixé dans la zone du pouce en bas. |
| `( Action )` | Lien contextuel ou bouton tertiaire | Souligné ou mis en avant avec couleur de marque. |
| `▓▓▓` | Zone multimédia : image, avatar, carte interactive | Rapport hauteur/largeur figé avec indicateur de chargement (Skeleton). |
| `◉━` / `━○` | Interrupteur à bascule (Toggle) | Transition animée (ex. Bascule Live / Hors-ligne). |
| `●` / `○` | Boutons radio (sélection unique) | Utilisés pour le choix de la pièce d'identité ou du moyen de déplacement. |
| `[x]` / `[ ]` | Cases à cocher (sélection multiple) | Utilisées pour les filtres et les CGU. |
| `▾` | Menu déroulant / Sélecteur | Bottom sheet sur mobile, dropdown natif sur Web Admin. |
| `{champ}` | Donnée dynamique issue du backend | Jamais de placeholder visible une fois chargé. |

---

## 2. Socle Commun Mobile (S-01 à S-13)

Ces écrans partagent la même structure logique dans les deux applications Flutter (`apps/erea_client` et `apps/erea_pro`).

### S-01 — Splash & S-02 — Onboarding
```text
┌─────────────────────────────────┐      ┌─────────────────────────────────┐
│              S-01               │      │              S-02               │
│                                 │      │  (Passer)                       │
│                                 │      │                                 │
│             [ LOGO ]            │      │          ▓▓▓▓▓▓▓▓▓▓▓▓           │
│              e R E A            │      │          ▓  ILLUST. ▓           │
│                                 │      │          ▓▓▓▓▓▓▓▓▓▓▓▓           │
│     Beauté & Soins à Kinshasa   │      │                                 │
│                                 │      │  Des soins professionnels       │
│                                 │      │  chez vous en quelques clics    │
│              ••••               │      │  Coupe, ongles, maquillage.     │
│                                 │      │              ● ○ ○              │
│       Vérification session...   │      │                                 │
│                                 │      │  [ Commencer ]                  │
└─────────────────────────────────┘      └─────────────────────────────────┘
```

### S-03 — Connexion & S-04 — Inscription
```text
┌─────────────────────────────────┐      ┌─────────────────────────────────┐
│              S-03               │      │              S-04               │
│  ←                               │      │  ←                               │
│                                 │      │                                 │
│  Bon retour !                   │      │  Créer un compte                │
│  Connectez-vous pour continuer. │      │  Rejoignez la communauté eREA.  │
│                                 │      │                                 │
│  Numéro de téléphone            │      │  Nom complet                    │
│  ┌───────────────────────────┐  │      │  ┌───────────────────────────┐  │
│  │ 🇨🇩 +243 | 89 000 0000     │  │      │  │ Yannick Mukendi           │  │
│  └───────────────────────────┘  │      │  └───────────────────────────┘  │
│                                 │      │  Numéro de téléphone            │
│  [ Se connecter ]               │      │  ┌───────────────────────────┐  │
│                                 │      │  │ 🇨🇩 +243 | 89 000 0000     │  │
│  ────────── OU ──────────       │      │  └───────────────────────────┘  │
│                                 │      │  [x] J'accepte les CGU et la    │
│  [ G Continuer avec Google ]    │      │      politique de confidentialité│
│  [  Continuer avec Apple ]     │      │                                 │
│                                 │      │  [ Valider mon inscription ]    │
│  Pas de compte ? (S'inscrire)   │      │                                 │
└─────────────────────────────────┘      └─────────────────────────────────┘
```

---

## 3. eREA Client : Écrans Clés de Commande

### C-01 — Accueil & C-05 — Devis Verrouillé
```text
┌─────────────────────────────────┐      ┌─────────────────────────────────┐
│              C-01               │      │              C-05               │
│  Bonjour, Eric ▾                │      │  ← Détail du devis              │
│  Kinshasa, Gombe (GPS actif)    │      │                                 │
│                                 │      │  Dégradé Homme + Barbe          │
│  Que souhaitez-vous aujourd'hui?│      │  Modalité : À domicile          │
│  ┌───────────────────────────┐  │      │                                 │
│  │ 🔍 Rechercher un soin...  │  │      │  Prix de base :      15 000 CDF │
│  └───────────────────────────┘  │      │  Déplacement (3,2 km):6 400 CDF │
│                                 │      │  Majoration nuit :        0 CDF │
│  Nos Services                   │      │  ────────────────────────────── │
│  ┌─────────┐┌─────────┐┌───────┐│      │  TOTAL À RÉGLER :    21 400 CDF │
│  │ 💈 Coif ││ 💅 Nails││💄 Make││      │  (Arrondi recommandé: 21 500 CDF)│
│  └─────────┘└─────────┘└───────┘│      │                                 │
│                                 │      │  Mode de paiement :             │
│  Prestataires Live à proximité  │      │  [●] Espèces direct au Pro      │
│  ▓▓▓ Salon Prestige (4.9 ★)     │      │                                 │
│  ▓▓▓ Yannick Coiff (4.8 ★)      │      │  ⏳ Devis garanti : 01:45       │
│                                 │      │                                 │
│  [ 🏠 Accueil ] [ 📑 Activité ] │      │  [ Confirmer la réservation ]   │
└─────────────────────────────────┘      └─────────────────────────────────┘
```

### C-06 — Recherche en Cours & C-10 — Suivi Temps Réel de l'Artisan

> [!IMPORTANT]
> **`SearchProMapPage` — 3 états distincts (implémentation réelle)** : L'écran `C-06` est une page plein-écran avec **carte en fond** (Google Maps ou fallback Kinshasa stylisé) et **bottom sheet dynamique** qui change selon l'état de la recherche.

```text
┌─────────────────────────────────┐   ┌─────────────────────────────────┐   ┌─────────────────────────────────┐
│  C-06a : État SEARCHING          │   │  C-06b : État NOT FOUND          │   │  C-06c : État FOUND              │
│                                 │   │                                 │   │                                 │
│  [eREA logo]          [🔔]      │   │  [eREA logo]          [🔔]      │   │  [eREA logo]          [🔔]      │
│                                 │   │                                 │   │                                 │
│  ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓ │   │  ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓ │   │  ▓▓ Carte GPS + Route dorée ▓▓ │
│  ▓  (●) Recherche d'un pro... ▓ │   │  ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓ │   │  ▓▓  [Marqueur Pro] → Client ▓▓ │
│  ▓  CARTE KINSHASA (markers)  ▓ │   │  ▓▓  CARTE KINSHASA (markers)  ▓ │   │  ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓ │
│  ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓ │   │  ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓ │   │                                 │
│                                 │   │                                 │   │  ── Bottom Sheet ───────────────│
│  ── Bottom Sheet ───────────────│   │  ── Bottom Sheet ───────────────│   │  [✂️ Coiffure homme             ]│
│  [✂️ Coiffure homme             ]│   │  [👥 Aucun professionnel        ]│   │  [●──●──○] Recherche✓ Estim. Confirm│
│  Recherche en cours   ↻         │   │  disponible autour de vous      │   │                                 │
│  [📍 Localisation détectée ✅]  │   │  [↺ Réessayer                  >]│   │  [Avatar] Chris Coiffure        │
│                                 │   │  [📍 Élargir la zone           >]│   │  ★ 4.8 (124 avis)               │
│  [✓]──[↻]──[○]                 │   │  [⚏ Changer de service         >]│   │  [Pro certifié] [Intervention]  │
│  Localisation Recherche Estim.  │   │  [🏪 Aller en salon partenaire  >]│   │  🚗 à 1,8 km · 6 min d'arrivée  │
│                                 │   │  ℹ La carte reste ouverte...    │   │                                 │
│  [ ↻  Recherche en cours...  ]  │   │  [✓]──[✓]──[✗]                 │   │  Service (Coiffure)  10 000 FC  │
│  La carte reste ouverte pendant │   │  Localisation Recherche Estimat.│   │  Déplacement         2 000 FC  │
│  la recherche.                  │   │                                 │   │  Total              12 000 FC  │
└─────────────────────────────────┘   └─────────────────────────────────┘   │  [ Confirmer la réservation → ]│
                                                                             │  Voir un autre pro              │
                                                                             └─────────────────────────────────┘
```

**États implémentés dans `search_pro_map_page.dart`** :
- `searching` : Spinner tournant, stepper `Localisation ✓ → Recherche ↻ → Estimation ...`, bouton désactivé.
- `notFound` : 4 tuiles d'action (Réessayer / Élargir la zone / Changer de service / Aller en salon), bannière info, stepper `Localisation ✓ → Recherche ✓ → Estimation ✗`.
- `found` : Carte pro (avatar initiales, rating, badges), décomposition du prix, bouton "Confirmer la réservation →", "Voir un autre pro", stepper `Recherche ✓ → Estimation ↻ → Confirmation`.

### C-10 — Suivi Temps Réel de l'Artisan

---

### C-NEW-1 — ServiceDetailPage & RequestPage (Redesign Yango)

```text
┌─────────────────────────────────┐      ┌─────────────────────────────────┐
│  ServiceDetailPage              │      │  RequestPage (style Yango)       │
│                                 │      │                                 │
│  ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓ │      │  [eREA logo]          [🔔]      │
│  ▓  Photo service plein écran ▓ │      │  ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓ │
│  ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓ │      │  ▓  CARTE KINSHASA + marqueurs ▓ │
│                                 │      │  ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓ │
│  Coiffure homme                 │      │                                 │
│  ★ 4.7 (320 avis)               │      │  ── Bottom Sheet ───────────────│
│                                 │      │  [✂️ Coiffure homme             ]│
│  [✂️ Coupe] [↗ Dégradé] [🧔 Barbe]│      │  Intervention express à Kinshasa│
│                                 │      │                                 │
│  ● Service à domicile ou salon  │      │  Où souhaitez-vous la prestation?│
│  ● Professionnels certifiés     │      │  [🏠 Le pro vient chez moi  ●]  │
│  ● Prix transparents            │      │  [🏪 Je vais au salon       ○]  │
│  ● Disponible dans 24 communes  │      │                                 │
│                                 │      │  [📍 Localisation détectée  ✅] │
│  [ Réserver ce service ]        │      │                                 │
│                                 │      │  [⚡ Pros certifiés][🛡 Rapide]  │
│                                 │      │  [ Voir l'estimation →         ]│
└─────────────────────────────────┘      └─────────────────────────────────┘
```

### C-NEW-2 — MessagesPage & OrderChatPage

```text
┌─────────────────────────────────┐      ┌─────────────────────────────────┐
│  MessagesPage (Onglet 3)        │      │  OrderChatPage                  │
│                                 │      │  ← Chris Coiffure               │
│  Messages                       │      │  Commande #4829                 │
│                                 │      │                                 │
│  ┌───────────────────────────┐  │      │                                 │
│  │ [●] Coiffure homme #4829  │  │      │  [Bulle Pro] Bonjour, j'arrive  │
│  │ Chris Coiffure · Il y a 5min│  │      │              dans 8 min 🚗      │
│  │ "Bonjour, j'arrive dans..." │  │      │                                 │
│  └───────────────────────────┘  │      │  [Bulle Client] Ok merci !      │
│  ┌───────────────────────────┐  │      │                                 │
│  │ [●] Manucure #4821        │  │      │                                 │
│  │ Terminée · Hier           │  │      │                                 │
│  │ "Merci pour votre confiance"│  │      │  ┌────────────────────────────┐│
│  └───────────────────────────┘  │      │  │ Écrire un message...        ││
│                                 │      │  └──────────────── [ Envoyer ] ┘│
│  [🏠 Accueil][📋 Rés.][💬 Msg●][👤 Profil]│      └─────────────────────────────────┘
└─────────────────────────────────┘
```

---

## 4. eREA Pro : Écrans Clés de l'Artisan

### P-06 — Accueil Pro & P-09 — Alerte d'Offre 30s
```text
┌─────────────────────────────────┐      ┌─────────────────────────────────┐
│              P-06               │      │              P-09 (Pop-up 30s)  │
│  Yannick M.          [ ◉━ LIVE] │      │  🚨 NOUVELLE COMMANDE !         │
│  Score : 98/100 · 4.9 ★         │      │                                 │
│                                 │      │          ┌──────────┐           │
│  Portefeuille : 48 500 CDF      │      │          │   00:23  │           │
│  Statut : Prêt pour des courses │      │          └──────────┘           │
│                                 │      │                                 │
│  Activité du jour               │      │  Service : Dégradé + Barbe      │
│  • 3 coupes réalisées           │      │  Commune : Bandalungwa          │
│  • Gains nets : 45 000 CDF      │      │  Distance : 2,4 km              │
│  • Commission eREA : 9 000 CDF  │      │  Rémunération : 21 500 CDF      │
│                                 │      │                                 │
│  Conseil terrain :              │      │                                 │
│  Forte demande autour du        │      │  [ ACCEPTER LA COURSE ]         │
│  Rond-point Victoire.           │      │                                 │
│  [ 💼 Missions ] [ 💰 Wallet ]  │      │  ( Décliner l'offre )           │
└─────────────────────────────────┘      └─────────────────────────────────┘
```

### P-11 — Intervention en Cours & P-15 — Portefeuille Wallet
```text
┌─────────────────────────────────┐      ┌─────────────────────────────────┐
│              P-11               │      │              P-15               │
│  Commande #4829                 │      │  Mon Portefeuille eREA          │
│  Client : Eric K.               │      │                                 │
│  Adresse : Bandal, Av. Kasa-Vubu│      │  Solde Disponible               │
│  Réf : Pharmacie du Peuple      │      │  ┌───────────────────────────┐  │
│                                 │      │  │  48 500 CDF               │  │
│  Statut actuel :                │      │  │  (~17,00 USD)             │  │
│  [●] En route vers le client    │      │  └───────────────────────────┘  │
│  [○] Arrivé sur site            │      │  Seuil minimum Live : 15 000 CDF│
│  [○] Soin démarré               │      │                                 │
│                                 │      │  [ + Recharger via Flexpaie ]   │
│  [ 1. JE SUIS ARRIVÉ ]          │      │                                 │
│  [ 2. DÉMARRER LA COUPE ]       │      │  Dernières transactions         │
│                                 │      │  • Recharge M-Pesa   +50 000 CDF│
│  ( Signaler un imprévu )        │      │  • Commission #4828   -4 300 CDF│
└─────────────────────────────────┘      └─────────────────────────────────┘
```

---

## 5. eREA Admin : Structure de la Console Web React

### Layout Type de l'Admin (`A-02 Shell`)
```text
┌──────────────────┬────────────────────────────────────────────────────────────────────────┐
│  eREA Admin 2.0  │ 🔔 3  ·  👤 Chantal (Super Admin)  ·  [ Déconnexion ]                  │
├──────────────────┼────────────────────────────────────────────────────────────────────────┤
│                  │  TABLEAU DE BORD OPÉRATIONNEL (KINSHASA)                               │
│  📊 Dashboard    │  ┌──────────────┐┌──────────────┐┌──────────────┐┌──────────────┐      │
│  🗺️ Carte Live   │  │ Pros Live    ││ Courses Jour ││ Commission   ││ Litiges Ouverts│   │
│  🛠️ Artisans     │  │   48 pros    ││   132 soins  ││  528 000 CDF ││   2 dossiers  │   │
│  📋 Validations  │  └──────────────┘└──────────────┘└──────────────┘└──────────────┘      │
│  👥 Clients      │                                                                        │
│  📑 Commandes    │  FILE D'ATTENTE DE VALIDATION KYC (SLA 24-48h)                         │
│  ⚖️ Litiges      │  ┌──────────────────┬──────────────┬──────────────┬─────────────────┐  │
│  💰 Finances     │  │ Nom Artisan      │ Service      │ Pièce soumise│ Action          │  │
│  ⭐ Avis         │  ├──────────────────┼──────────────┼──────────────┼─────────────────┤  │
│  ⚙️ Paramètres   │  │ Yannick Mukendi  │ Coiffure H.  │ Carte CENI   │ [ Auditer (10) ]│  │
│  🛡️ Équipe Admin │  │ Sarah Bondo      │ Makeup/Nails │ Passeport RDC│ [ Auditer (10) ]│  │
│  📜 Audit Logs   │  └──────────────────┴──────────────┴──────────────┴─────────────────┘  │
└──────────────────┴────────────────────────────────────────────────────────────────────────┘
```
