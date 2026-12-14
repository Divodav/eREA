# 11 — Design System & Charte Graphique eREA

> **Projet** : eREA Marketplace — Beauté & Soins à la demande  
> **Bibliothèque partagée** : `packages/erea_ui` (Flutter) & Tailwind CSS (React Web)  
> **Dernière mise à jour** : Octobre 2026

---

## 1. Identité de Marque, Logo Officiel & Philosophie Visuelle

eREA est une place de marché de beauté et de soins à la demande en RDC. Son identité associe la créativité et le style à la confiance nécessaire pour réserver un professionnel et gérer une prestation.

- **Archétype** : le Guide (expertise, confiance et clarté), avec une expression secondaire de Créateur (style, beauté et expression personnelle).
- **Proposition de valeur** : permettre au client de trouver et réserver un professionnel de beauté à proximité, tout en donnant au professionnel les outils pour développer et gérer son activité.
- **Publics** : clients qui recherchent un service fiable et simple; professionnels qui veulent être visibles, recevoir des demandes et suivre leur activité; équipe d'administration qui doit piloter le service avec précision.
- **Voix** : chaleureuse, claire, fiable et valorisante. Les textes sont en français simple, expliquent les conséquences d'une action et évitent les promesses non garanties.
- **Signature officielle** : **« VOTRE STYLE, EN UN CLIC. »**

Le jaune eREA **`#FFCC00`** est l'accent numérique de référence. Le noir onyx **`#0F0F11`** porte les textes et les surfaces sombres; le blanc **`#FFFFFF`** et le papier **`#FBFBF8`** créent les surfaces claires. Les écrans clairs privilégient la confiance et la lecture; l'Admin et les vues sombres du Pro privilégient la concentration. Le texte posé sur le jaune reste noir.

### 1.1. Déclinaisons Officielles du Logo eREA

Le logo eREA se décline en 5 versions maîtresses adaptées à chaque contexte d'affichage :

1. **Version Fond Clair (`logo.png`)** : 
   - Fond transparent, monogramme `è` noir onyx (#0F0F11) surmonté d'un point jaune, lettrage `REA` jaune avec la lettre `A` stylisée sous forme de tondeuse de précision professionnelle.
   - Signature en bas : `VOTRE STYLE, EN UN CLIC.` en noir onyx.
   - Utilisation : Navbar claire, courriers, documents officiels, interfaces sur fond blanc.

2. **Version Fond Sombre (`logo_dark.png`)** :
   - Fond transparent, monogramme `è` blanc pur (#FFFFFF) avec point jaune, lettrage `REA` et tondeuse jaune avec accents nets.
   - Signature en bas : `VOTRE STYLE, EN UN CLIC.` en blanc pur.
   - Utilisation : Console eREA Admin, écrans Splash, Footer sombre, mode nuit de l'application Pro.

3. **Version Jaune Marque (`logo_yellow.png` / `logo_card_yellow.png`)** :
   - Fond jaune marque (#FFCC00), lettrage et tondeuse en noir profond avec point d'accent blanc pur.
   - Utilisation : Bannières promotionnelles, supports événementiels, écrans de transition.

4. **Monogramme & Icône d'Application (`icon_512.png`, `favicon.png`, `favicon.svg`)** :
   - Monogramme `è` emblématique centré sur un squircle jaune (#FFCC00).
   - Utilisation : Icônes d'application mobile, favicons navigateurs web, avatars et badges de notification.

5. **Spécifications Techniques du Logo** :
   - **Ratio horizontal étalon** : `2.40:1` (ex: 744 × 310 px).
   - **Zone de protection minimale** : 15% de la hauteur du logo sur les 4 côtés.
   - **Interdiction formelle** : toute déformation ou altération de la tondeuse intégrée dans la lettre `A`.
   - Les icônes d'interface utilisent un trait cohérent de 1,5 à 2 px (ou dp); conserver une même famille d'icônes dans un écran.

---

## 2. Palette Chromatique & Tokens de Couleur

```text
┌──────────────────┐  ┌──────────────────┐  ┌──────────────────┐
│   JAUNE eREA     │  │   NOIR PROFOND   │  │    BLANC PUR     │
│    #FFCC00       │  │     #0F0F11      │  │     #FFFFFF      │
│  (Brand Primary) │  │   (Dark Canvas)  │  │  (Light Canvas)  │
└──────────────────┘  └──────────────────┘  └──────────────────┘
```

### 2.1. Tokens Primitifs (Charte de Base)

| Nom du Token | Valeur Hexadécimale | Code RGB | Utilisation Principale |
| :--- | :--- | :--- | :--- |
| `erea-yellow` | **`#FFCC00`** | `rgb(255, 204, 0)` | Couleur primaire, boutons CTA principaux, marqueurs carte actifs, étoiles. |
| `erea-yellow-hover`| **`#E6B800`** | `rgb(230, 184, 0)` | État survol / appui des boutons primaires. |
| `erea-black` | **`#0F0F11`** | `rgb(15, 15, 17)` | Arrière-plan de la console Admin et de l'app Pro en mode sombre, texte fort. |
| `erea-surface` | **`#1A1A1E`** | `rgb(26, 26, 30)` | Fond des cartes et conteneurs sur thème sombre. |
| `erea-white` | **`#FFFFFF`** | `rgb(255, 255, 255)`| Fond principal de l'application Client (clarté et confiance). |

### 2.2. Architecture des tokens

Les styles partagés suivent trois couches afin de garder les mêmes intentions entre Flutter et React :

1. **Primitifs** : palette brute (`erea-yellow`, `erea-black`, `erea-white`, couleurs d'état).
2. **Sémantiques** : rôle visuel (`brand-primary`, `bg-canvas`, `bg-surface`, `text-strong`, `text-muted`, `border-default`).
3. **Composants** : propriétés d'un composant (`button-primary-bg`, `button-primary-text`, `card-radius`, `field-focus-ring`).

Les thèmes clairs et sombres peuvent choisir des surfaces différentes, mais leurs accents, statuts, textes et états interactifs gardent le même sens.

### 2.3. Tokens Sémantiques (Statuts Applicatifs)

| Statut Métier | Nom du Token | Valeur Hex | Exemple d'Application |
| :--- | :--- | :--- | :--- |
| **Succès** | `erea-success` | **`#10B981`** | Course `completed`, recharge Flexpaie validée, profil approuvé. |
| **Alerte / En cours**| `erea-warning`| **`#F59E0B`** | Course `in_progress`, attente de réponse (30s), solde proche du seuil. |
| **Erreur / Danger** | `erea-danger` | **`#EF4444`** | Course `cancelled`, pénalité appliquée, rejet KYC, solde insuffisant. |
| **Information** | `erea-info` | **`#0EA5E9`** | Course `pending` (recherche active), notification informative. |
| **Neutre** | `erea-neutral` | **`#64748B`** | Textes secondaires, bordures inactives, mentions d'horodatage. |

> [!CAUTION]
> **Règle d'accessibilité stricte (WCAG AA)** : Sur fond jaune `erea-yellow` (`#FFCC00`), le texte doit **impérativement être noir** (`#0F0F11` ou `#000000`). L'écriture blanche sur fond jaune est formellement proscrite en raison d'un contraste insuffisant.

---

## 3. Typographie & Hiérarchie Textuelle

Le système utilise au plus deux familles, déjà chargées dans les interfaces :
1. **Montserrat** : Dédiée aux titres d'impact, logos, chiffres de prix et boutons CTA.
2. **Inter** : Dédiée au corps de texte, descriptions de soins, formulaires et mentions légales.

Un écran n'emploie pas plus de quatre tailles de texte ni plus de trois graisses. Les montants, compteurs et identifiants utilisent des chiffres tabulaires; leur mise en forme ne doit pas remplacer le libellé ni l'unité CDF.

```text
ÉCHELLE TYPOGRAPHIQUE eREA :

Display      26px / 700 Bold      Titre principal et valeur mise en avant
Section      18px / 600 Semibold  Titre de section et détail important
Body         14px / 400 Regular   Descriptions, formulaires et boutons
Caption      12px / 400 Regular   Aide, statuts, horodatages et mentions
```

Pour les montants, utiliser Inter avec chiffres tabulaires (`font-variant-numeric: tabular-nums`) dans ces mêmes tailles; ne pas ajouter une police monospace à l'interface.

---

## 4. Échelle Spatiale, Grille & Rayons de Courbure

### 4.1. Grille et Espacements (Base 8 dp)
Les espacements suivent une grille de 8 dp et restent des multiples de 4 dp :
- `4 dp` : Micro-espacement (entre une icône et son libellé).
- `8 dp` : Espacement compact (entre deux badges ou options).
- `16 dp` : **Marge latérale standard sur tous les écrans mobiles**.
- `24 dp` : Séparation entre deux sections logiques d'un écran.
- `32 dp` à `48 dp` : Respirations de bas de page ou marges d'en-tête.

Le padding des cartes est de 20 à 24 dp sur mobile et de 24 à 32 dp sur desktop.

### 4.2. Rayons de Courbure (Border Radius)
eREA adopte des formes arrondies et douces, inspirées de l'univers des cosmétiques :
- `rounded-xl` (**12 dp**) : Champs de saisie texte, petits boutons d'action secondaire.
- `rounded-2xl` (**16 dp**) : Cartes de prestataires, modales de confirmation.
- `rounded-3xl` (**24 dp**) : Tiroirs du bas (Bottom Sheets), bannières promotionnelles.
- `rounded-full` (**9999 dp**) : Pastilles de filtre (Pills), boutons d'appel flottants et avatars.

---

## 5. Composants UI Partagés (`packages/erea_ui`)

### 5.1. Bouton Principal (`ReaButton`)
- **Hauteur tactile minimale** : **48 dp** (confort d'usage au pouce).
- **Positionnement** : Épinglé en bas d'écran (*Sticky Bottom Bar*) sur les étapes critiques (validation de devis, acceptation de course, confirmation de fin de soin).
- **États intégrés** : Actif, Pressé, Focus, Désactivé (fond grisé, clic inopérant) et Chargement (spinner avec libellé conservé).

### 5.2. Badges de Statut (`ReaBadge`)
Indicateurs visuels associant une pastille de couleur (`dot`) et un libellé clair :
- `Recherche en cours` : Pastille bleue pulsante + fond bleu très clair.
- `En route / En soin` : Pastille ambre + fond ambre clair.
- `Terminé` : Pastille verte + fond vert émeraude clair.
- `Annulé` : Pastille grise ou rouge + fond neutre.

### 5.3. Champ de Téléphone Congolais (`ReaPhoneField`)
- Préfixe figé : Drapeau de la RDC 🇨🇩 + Indicatif international **`+243`**.
- Masque de saisie : `XX XXX XXXX` (9 chiffres après l'indicatif).
- Validation instantanée en cas de chiffre manquant ou de format incorrect.

---

## 6. Ergonomie Mobile & « Zone du Pouce » (Thumb Zone)

Sur les smartphones à grand écran, plus de 75 % des interactions s'effectuent à une seule main avec le pouce :

```text
┌─────────────────────────────────┐
│ [ Zone difficile d'accès ]      │ ➔ Header informatif, retour, nom de l'écran.
│                                 │
│ [ Zone naturelle de confort ]   │ ➔ Sélection de la prestation, choix de la date,
│                                 │   lecture des avis et de la carte.
│                                 │
│ [ ZONE IDÉALE DU POUCE ]        │ ➔ BOUTON D'ACTION PRINCIPAL (CTA) :
│  ┌───────────────────────────┐  │   "Valider la commande", "Accepter l'offre",
│  │ [ VALIDER MON SOIN ]      │  │   "Terminer la prestation".
│  └───────────────────────────┘  │
└─────────────────────────────────┘
```

---

## 7. Accessibilité, états et feedback

- Les cibles tactiles mesurent au moins **48 × 48 dp** sur Android et **44 × 44 pt** sur iOS. Les contrôles de l'Admin et du site atteignent 48 px sur les petits écrans.
- Le clavier permet d'atteindre les contrôles dans un ordre logique; le focus reste visible et les dialogues se ferment avec `Escape`.
- Le contraste minimal est de **4,5:1** pour le texte courant et de **3:1** pour le grand texte. La couleur n'est jamais le seul indicateur d'un statut.
- Chaque composant interactif présente les états par défaut, appuyé/survolé, focus, chargement/désactivé et erreur/vide. Une action en cours garde un libellé compréhensible par les lecteurs d'écran.
- Une recherche vide ou sans résultat explique la situation et propose une suite utile. Les listes vides guident vers l'action suivante; une erreur indique comment réessayer sans masquer des données potentiellement périmées.
- Les animations respectent le réglage système de réduction des mouvements. Les ombres des surfaces colorées sont teintées, jamais noir pur.
