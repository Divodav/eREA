---
name: skill-erea-geo-dispatch
description: Moteur géospatial, algorithmes d'appariement (dispatch) et spécificités de la ville de Kinshasa pour eREA (24 communes, calcul tarifaire dynamique, majoration de nuit 22h-06h, floutage de coordonnées client et intégration WhatsApp). Utilise cette compétence pour gérer la géolocalisation, les algorithmes de recherche de proximité, les règles d'annulation et la tarification kilométrique.
---

# Compétence Moteur Géospatial, Dispatch & Réalités de Kinshasa eREA

Cette compétence documente et régit toutes les fonctionnalités relatives à la cartographie, au moteur de dispatching de commandes, à la tarification dynamique basée sur la distance et aux réalités géographiques et télécoms de la ville-province de **Kinshasa** (RDC).

---

## Quand utiliser cette compétence

- Implémentation ou ajustement de l'algorithme de dispatching et de recherche de prestataires autour d'un point géographique.
- Calcul de l'estimation tarifaire dynamique (distance Google Distance Matrix, tarif kilométrique, majoration nocturne).
- Gestion de la liste et de la cartographie des **24 communes officielles de Kinshasa** (`packages/erea_core/lib/src/app_constants.dart`).
- Application des règles de protection de la vie privée du client (**Location Fuzzing**).
- Implémentation des règles d'annulation de course (délai de grâce de 3 minutes, pénalité en cas d'annulation abusive du pro).
- Gestion des flux de déplacement : **Pro se déplace (À domicile)** vs **Client se déplace (Au salon)**.
- Intégration de la communication d'approche par **WhatsApp** (`whatsapp://send?phone=...`).

---

## Les 24 Communes Officielles de Kinshasa

Le système eREA s'appuie sur la nomenclature administrative officielle de Kinshasa :
1. **Bandalungwa**
2. **Barumbu**
3. **Bumbu**
4. **Gombe**
5. **Kalamu**
6. **Kasa-Vubu**
7. **Kimbanseke**
8. **Kinshasa**
9. **Kisenso**
10. **Lemba**
11. **Limete**
12. **Lingwala**
13. **Makala**
14. **Maluku**
15. **Masina**
16. **Matete**
17. **Mont-Ngafula**
18. **Ndjili**
19. **Ngaba**
20. **Ngaliema**
21. **Ngiri-Ngiri**
22. **Nsele**
23. **Oua** (Selembao)
24. **Kintambo**

> **Réalité terrain** : À Kinshasa, la numérotation des rues est souvent absente ou imprécise. Les applications doivent toujours prévoir un champ textuel pour les **repères visuels locaux** (ex: *« En face de la station Total, après le rond-point Ngaba »*).

---

## Formule et Moteur de Tarification Dynamique

Le montant total estimé de la course $P_{total}$ est calculé selon la formule contractuelle définie au CDC :

$$P_{total} = P_{base} + F_{km} + F_{km} \times (M_{nuit} - 1)$$

où $F_{km} = \lceil D \times T_{km} / 500 \rceil \times 500$ ; la majoration de nuit est elle aussi arrondie aux 500 CDF supérieurs. Calcul effectué uniquement côté serveur (`store_quote`).

| Paramètre | Description | Règle Métier |
| :--- | :--- | :--- |
| $P_{base}$ | Prix de la prestation | **Tarif unique fixé par l'admin** (`service_tariffs.price_cdf`), jamais par le pro ni par le client |
| $D$ | Distance en kilomètres | Calculée via Google Distance Matrix API (ou formule de Haversine en repli) |
| $T_{km}$ | Tarif au kilomètre | Configuré dans l'admin (`app_settings.km_cdf`) |
| $M_{nuit}$ | Multiplicateur de nuit | `app_settings.night_multiplier` (1,25 par défaut) entre `night_start` et `night_end` (22 h – 6 h, heure de Kinshasa), appliqué aux frais de déplacement |

### Dispatch
- `store_quote` invite jusqu'à **5 pros** dont la distance routière dépasse au plus de **2 km** celle du plus proche ; le prix est calculé sur le plus proche.
- `advance_dispatch` propose la demande à un pro à la fois (`offer_seconds`), dans l'ordre de distance, jusqu'à `search_seconds`.
- Si le pro se désiste après acceptation, `cancel_order` remet la commande en recherche parmi les pros jamais sollicités.

### Modalités de Déplacement
1. **Le Pro se déplace (À domicile)** :
   - Ajout des frais de déplacement calculés selon la formule ci-dessus.
   - Vérification du rayon d'intervention accepté par le pro (`home_service_radius` en km).
2. **Le Client se déplace (Au salon)** :
   - Distance facturée = $0$ (pas de frais de déplacement ajoutés au prix de base).
   - Affichage de l'adresse et de l'emplacement GPS fixe du salon du prestataire.

---

## Politique d'Annulation & Pénalités

```text
[Réservation créée]
       │
       ▼ (< 3 minutes après acceptation)
[Annulation Client ou Pro] ─────────► Sans aucun frais ni pénalité
       │
       ▼ (> 3 minutes après acceptation)
[Annulation par le Pro (Abusive)] ──► Retrait d'un forfait de pénalité sur le Wallet
                                      + Dégradation de la note algorithmique de dispatch
```

---

## Protection de la Vie Privée (Location Fuzzing)

- **Avant acceptation** : Les professionnels reçoivent l'indication de la commune ou un point flouté à un rayon d'incertitude d'environ 300 à 500 mètres. La position exacte de l'appartement/maison du client n'est pas transmise.
- **Après acceptation** : Les coordonnées réelles de destination sont déverrouillées pour permettre au pro de naviguer avec Google Maps / Waze.

---

## Anti-Modèles Géographiques & Réseau

- ❌ **Requêtes Google Maps sans mise en cache** : Ne jamais appeler l'API payante Google Distance Matrix à chaque changement de pixel. Mettre en cache les distances calculées pour un couple origine/destination donné pendant la session de commande.
- ❌ **Supposer une couverture GPS parfaite** : Les zones denses ou intérieurs de bâtiments à Kinshasa peuvent faire chuter la précision GPS. Toujours accepter un rayon d'imprécision et proposer un sélecteur de commune assisté.
- ❌ **Bloquer le flux sans connexion WhatsApp** : Toujours proposer en alternative un appel téléphonique cellulaire standard (`tel:+243...`) si le client n'a pas WhatsApp installé.
