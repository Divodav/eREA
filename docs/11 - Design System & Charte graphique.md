# 11 — Design System & Charte Graphique eREA

> **Projet** : eREA Marketplace — Beauté & Soins à la demande  
> **Bibliothèque partagée** : `packages/erea_ui` (Flutter) & Tailwind CSS (React Web)  
> **Dernière mise à jour** : Octobre 2026

---

## 1. Identité de Marque, Logo Officiel & Philosophie Visuelle

L'identité visuelle d'eREA allie l'énergie, l'élégance et la rigueur professionnelle. Conçue pour ressortir avec force et distinction sur les écrans mobiles et web :
- **Le Jaune eREA (#FCBA00 / #FFC500)** incarne la lumière, le prestige, la beauté rayonnante et l'optimisme.
- **Le Noir onyx (#111015 / #0F0F11)** confère une assise prestigieuse, premium et structurée.
- **Le Blanc pur (#FFFFFF)** apporte la clarté et l'éclat des contrastes.
- **Signature officielle** : **« VOTRE STYLE, EN UN CLIC. »**

### 1.1. Déclinaisons Officielles du Logo eREA

Le logo eREA se décline en 5 versions maîtresses adaptées à chaque contexte d'affichage :

1. **Version Fond Clair (`logo.png`)** : 
   - Fond transparent, monogramme `è` noir onyx (#111015) surmonté d'un point jaune or (#FCBA00), lettrage `REA` jaune or avec la lettre `A` stylisée sous forme de tondeuse de précision professionnelle.
   - Signature en bas : `VOTRE STYLE, EN UN CLIC.` en noir onyx.
   - Utilisation : Navbar claire, courriers, documents officiels, interfaces sur fond blanc.

2. **Version Fond Sombre (`logo_dark.png`)** :
   - Fond transparent, monogramme `è` blanc pur (#FFFFFF) avec point jaune or (#FCBA00), lettrage `REA` et tondeuse jaune or avec accents nets.
   - Signature en bas : `VOTRE STYLE, EN UN CLIC.` en blanc pur.
   - Utilisation : Console eREA Admin, écrans Splash, Footer sombre, mode nuit de l'application Pro.

3. **Version Jaune Marque (`logo_yellow.png` / `logo_card_yellow.png`)** :
   - Fond jaune doré marque (#FCBA00), lettrage et tondeuse en noir profond avec point d'accent blanc pur.
   - Utilisation : Bannières promotionnelles, supports événementiels, écrans de transition.

4. **Monogramme & Icône d'Application (`icon_512.png`, `favicon.png`, `favicon.svg`)** :
   - Monogramme `è` emblématique centré sur un squircle jaune or (#FCBA00).
   - Utilisation : Icônes d'application mobile, favicons navigateurs web, avatars et badges de notification.

5. **Spécifications Techniques du Logo** :
   - **Ratio horizontal étalon** : `2.40:1` (ex: 744 × 310 px).
   - **Zone de protection minimale** : 15% de la hauteur du logo sur les 4 côtés.
   - **Interdiction formelle** : Toute déformation d'anamorphose ou altération de la tondeuse intégrée dans la lettre `A`.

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

### 2.2. Tokens Sémantiques (Statuts Applicatifs)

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

Le système typographique combine deux polices modernes et hautement lisibles :
1. **Montserrat** : Dédiée aux titres d'impact, logos, chiffres de prix et boutons CTA.
2. **Inter** : Dédiée au corps de texte, descriptions de soins, formulaires et mentions légales.

```text
ÉCHELLE TYPOGRAPHIQUE eREA :

Display XL   40px / 900 Black     "eREA" (Splash, Titres vitrine)
Titre 1      28px / 800 Extrabold "Choisissez votre soin"
Titre 2      22px / 700 Bold      "Dégradé Homme + Barbe"
Titre 3      18px / 600 Semibold  "Détail de la commande"
Body Large   16px / 500 Medium    Textes de présentation, libellés boutons
Body Regular 14px / 400 Regular   Descriptions de prestations, explications
Caption      12px / 400 Regular   Horodatages, mentions légales, aide
Monospace    13px / 600 Semibold  Montants en CDF, codes de parrainage, IDs
```

---

## 4. Échelle Spatiale, Grille & Rayons de Courbure

### 4.1. Grille et Espacements (Base 8 dp)
Tous les espacements (marges internes `padding` et externes `margin`) respectent des multiples de 8 dp :
- `4 dp` : Micro-espacement (entre une icône et son libellé).
- `8 dp` : Espacement compact (entre deux badges ou options).
- `16 dp` : **Marge latérale standard sur tous les écrans mobiles**.
- `24 dp` : Séparation entre deux sections logiques d'un écran.
- `32 dp` à `48 dp` : Respirations de bas de page ou marges d'en-tête.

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
- **États intégrés** : Actif, Pressé, Désactivé (fond grisé, clic inopérant), Chargement (spinner centré, texte masqué).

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

### 5.4. Indicateur d'Étapes (`_ProSearchStepper`)
Composant de progression à **3 étapes horizontales** utilisé dans `RequestPage` et `SearchProMapPage` pour guider le client dans son parcours de réservation.

```text
  ┌─────────────────────────────────────────────────────┐
  │  ●━━━━━━━━━━━━━━●━━━━━━━━━━━━━━○                   │
  │  Recherche      Estimation      Confirmation         │
  │  Terminé        En cours        À venir              │
  └─────────────────────────────────────────────────────┘
```

**Règles visuelles :**
- Étape **terminée** (`done=true`) : Cercle plein jaune `#FFCC00` + icône ✓ blanche.
- Étape **active** (`active=true`) : Cercle plein jaune `#FFCC00` + numéro en noir.
- Étape **à venir** : Cercle gris `#E5E7EB` + numéro gris.
- Étape **indisponible / échouée** (`failed=true`) : Cercle gris + icône `•••`.
- Connecteur entre étapes : ligne de 2dp, jaune si l'étape de gauche est terminée, grise sinon.
- Labels sur 2 lignes : nom de l'étape (bold) + sous-titre de statut (caption gris).

**Variantes de steps selon l'écran :**

| Écran | Steps |
| :--- | :--- |
| `RequestPage` | `Prestation → Estimation → Confirmation` |
| `SearchProMapPage` (searching) | `Localisation → Recherche → Estimation` |
| `SearchProMapPage` (notFound) | `Localisation → Recherche → Estimation ✗` |
| `SearchProMapPage` (found) | `Recherche → Estimation → Confirmation` |

### 5.5. Carte Service (`_ServicePhotoCard`)
Card carrée (ratio **1:1**) avec photo en fond `BoxFit.cover`, gradient overlay bas-noir, titre Montserrat 12dp/800 blanc et sous-titre Inter 10dp/600 jaune. Les 3 cards sont affichées dans un `Row` avec `Expanded` — **pas de scroll horizontal**. Photos stockées dans `packages/erea_mobile/assets/images/services/`.

### 5.6. Tuile d'Action (`_ActionTile`)
Composant utilisé dans l'état `notFound` de `SearchProMapPage`. Structure :
- Icône 40×40dp sur fond jaune 15% opacité, rayon 10dp.
- Titre Montserrat 14dp/700 + sous-titre Inter 12dp gris.
- Chevron droit `›` en fin de ligne.
- Tap → callback fonctionnel (recherche, navigation, retour).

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
