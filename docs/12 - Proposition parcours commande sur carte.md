# eREA — De l’estimation à l’arrivée, sur une seule carte

**Proposition produit et vérification métier · 20 novembre 2026 · Kinshasa**

Pour une coiffure à domicile, le client devrait pouvoir faire deux gestes après avoir choisi sa prestation. **« Voir l’estimation »** affiche les professionnels disponibles et leur fourchette en CDF. **« Confirmer la commande »** les sollicite et lance le compteur. Quand l’un d’eux accepte, sa photo reste sur la carte, son prix devient définitif et le client voit son approche. Au salon, le sens du déplacement s’inverse.

Je recommande de reprendre de Yango la continuité entre le choix du lieu, le prix et le suivi dans un panneau au bas de la carte. Pour eREA, l’information déterminante est différente : chaque artisan peut avoir son propre tarif. Le client doit donc savoir, avant de confirmer, le maximum qu’il pourra devoir en espèces. [Parcours de commande décrit par Yango](https://yango.com/fr_int/support/taxi-all-app-yango/how-to-order/order/)

## Ce qui se passe aujourd’hui

| Étape vérifiée | Comportement actuel | Conséquence |
|---|---|---|
| Voir l’estimation à domicile | La carte appelle `discover-providers`, puis `quote-order` interroge à nouveau `quote_candidates`. Le premier résultat fournit des épingles anonymes et arrondies. Le second produit un devis. | Une disponibilité peut changer entre les deux lectures. Un Pro peut aussi figurer au premier comptage et être écarté du devis. Aucune invitation ne part encore. |
| Calcul du devis | Le serveur prend le tarif de base du premier candidat, puis conserve ceux ayant la même base et une distance ne dépassant pas celle de référence de plus de 0,05 km. Le devis renvoie un total unique. | Un Pro proche, disponible et légèrement plus cher peut disparaître. Remplacer le texte du total par deux nombres ne suffirait pas. |
| Confirmer | La carte présente déjà le prix, puis « Continuer » ouvre une page de devis avec sa propre minuterie de validité. « Confirmer la commande » crée la commande et ouvre la page de suivi. | Le client voit plusieurs écrans d’attente. La réservation proprement dite commence bien à la confirmation. |
| Recevoir la demande | Le serveur invite un Pro à la fois. En production, la commande dispose de 180 s et chaque offre de 30 s maximum. Les deux applications calculent le temps restant avec l’horloge du téléphone. | Les deux compteurs représentent aujourd’hui des délais différents. Une simple modification visuelle ne peut pas les rendre cohérents. |
| Suivre l’approche | Le Pro envoie déjà sa position. Le contrôleur de commande relit les données toutes les 6 s. La carte de suivi présente des marqueurs de destination et de position dans un bloc de 210 pixels de haut. | Il existe une base GPS réutilisable. Il manque une carte continue, une ligne routière et l’indication de fraîcheur de la position. |
| Entendre l’offre | Le contrôleur Pro déclenche une vibration et un son système lorsqu’il découvre une nouvelle première offre. Trois appareils ont un jeton enregistré en production et les deux entrées de configuration du relais push sont présentes. | L’alerte au premier plan existe. La présence des jetons ne démontre ni la livraison ni un son audible sur un téléphone verrouillé. |

**Ce que disent les commandes réelles.** Sur les sept jours précédant la vérification, la production contient **7 commandes**. Les 2 terminées ont chacune une seule offre acceptée et un seul débit de commission en CDF correspondant au tarif enregistré. Parmi les 5 annulées, **3 n’ont aucune offre horodatée comme émise**, et 2 en ont au moins une. Ce petit échantillon inclut potentiellement des essais. Il montre pourquoi le support doit pouvoir distinguer une absence d’envoi, un refus, une expiration et une annulation par l’utilisateur. Une offre émise ne prouve pas qu’un téléphone a sonné.

## L’écran que je propose

La carte occupe l’écran. Une pastille en haut rappelle « Coiffure homme · À domicile ». Un bouton permet de revenir sur sa position. Le panneau du bas conserve la même place et change de contenu au fil de la commande. Exemple illustratif avec deux professionnels :

| Moment | Sur la carte | Dans le panneau du client | Dans eREA Pro |
|---|---|---|---|
| Estimation | Deux photos en cercle, positions approximatives, point de rendez-vous ajustable. | **2 professionnels disponibles · 10 000 à 20 000 CDF**. « Le prix dépend du Pro qui accepte. Maximum à payer : 20 000 CDF. » Bouton **Confirmer la commande**. | Le Pro poursuit son activité. Aucun signal pour une simple consultation. |
| Confirmation enregistrée | Même caméra et mêmes repères. Le lieu est désormais fixé. | **Demande envoyée · 00:45**. Action secondaire « Annuler ». | Les Pros invités voient chacun leur propre prix, commission, net, zone et temps restant. Actions « Accepter » et « Refuser ». |
| Acceptation | Seul le portrait du Pro retenu reste au premier plan. Le trajet et la destination apparaissent. | **Mireille arrive · environ 8 min**. **Prix confirmé : 15 000 CDF**. Contact et détails accessibles. | La gagnante reçoit le lieu exact et le guidage. Les autres offres se ferment et leur alerte s’arrête. |
| Arrivée et prestation | La carte garde le lieu de rendez-vous. Le panneau prend plus de place pour les actions utiles. | « Mireille est arrivée », puis « Prestation en cours ». À la fin : **15 000 CDF à régler en espèces**, puis notation. | « Je suis arrivé », « Commencer », puis « Terminer ». La clôture comptabilise une seule commission. |

Les personnes, montants, durée de 45 s et temps de trajet de cet exemple illustrent l’interface. Les valeurs affichées en situation réelle proviennent du serveur.

**Les portraits.** Utiliser la photo de profil choisie pour être visible par les clients. Informer le Pro lors de l’activation du Live et lui permettre de préférer un pictogramme. Les pièces et selfies KYC restent réservés à la validation. Avant attribution, envoyer au client une miniature et une position de zone, avec un identifiant limité à l’estimation. Quand deux Pros occupent la même zone, montrer leurs photos légèrement superposées avec le nombre. Une photo absente ou lente à charger laisse un cercle avec pictogramme. Le nombre, les prix et le bouton restent accessibles même sans fond de carte.

**Le geste sur la carte.** Avant confirmation, déplacer le point de rendez-vous et valider le nouveau lieu actualise l’estimation. Explorer la carte pour voir les portraits ne doit ni déplacer le rendez-vous ni invalider le prix. Après confirmation, zoomer, déplacer la caméra ou rouvrir l’application conserve la commande. Le client peut réactiver le cadrage du trajet avec « Recentrer ».

**Au salon.** Au premier affichage, les portraits sont placés au salon proposé et la fourchette couvre les salons éligibles dans le rayon autour du client. Toucher une photo affiche le salon, l’adresse et le tarif. Une fois le salon choisi, le panneau affiche son prix exact et « Confirmer au salon ». L’invitation concerne ce lieu uniquement. Après acceptation, la carte guide **le client vers le salon**. Le Pro voit « Client attendu » puis « Client accueilli ». Son GPS personnel n’a pas à apparaître en mouvement. Réutiliser les horaires partagés, revérifier l’ouverture côté serveur et distinguer « horaires non renseignés » de « fermé ».

## Prix et disponibilité

1. **Une estimation cohérente.** Une seule demande applicative renvoie le même ensemble de candidats pour les portraits, le nombre, le prix minimum et le maximum. En interne, le serveur peut calculer plusieurs itinéraires. À domicile, il filtre le service actif en CDF, le KYC, le compte actif, le mode Live, la disponibilité, la fraîcheur GPS, le rayon et la règle wallet/promo. Aujourd’hui la sélection est limitée aux 6 candidats les plus proches. En salon, mesurer la distance du client au **salon**, puis vérifier que le professionnel peut effectivement y recevoir le client.
2. **Le prix appartient à l’offre de chaque Pro.** À domicile, prendre sa base de prestation et ses frais de trajet. En production, le rayon vaut 8 km et le tarif de déplacement 2 000 CDF/km. Entre 22 h et 6 h à Kinshasa, le multiplicateur en vigueur est 1,25 sur les **frais de déplacement**. Au salon, les frais de déplacement facturés sont nuls. Conserver le détail et les mêmes arrondis CDF pour le devis, le client, le Pro et la comptabilité.
3. **Le plafond engage eREA.** La fourchette est le minimum et le maximum des totaux réellement proposés. Deux offres de 10 000 et 20 000 CDF donnent « 10 000 à 20 000 CDF ». Une seule offre, ou plusieurs offres identiques, donnent un prix unique. Zéro offre donne « Aucun Pro disponible pour ce service ici », avec modification du lieu ou nouvel essai. La confirmation autorise au plus le plafond affiché. Le premier Pro éligible qui accepte peut avoir un tarif supérieur au minimum : le préciser au client. Un dépassement exige une nouvelle estimation et son accord.
4. **Une confirmation résistante aux coupures.** Sauvegarder côté serveur un identifiant d’estimation, sa validité et le détail des offres. Au clic, revalider les candidats de cette estimation. Si la validité a expiré, afficher le résultat actualisé et demander confirmation. Si tous sont partis, rester sur la carte avant de lancer le compte à rebours. Réutiliser la contrainte unique sur le devis et la protection contre deux commandes actives pour le même client. Si la réponse réseau se perd, rechercher la commande existante avant de proposer de réessayer.
5. **Au premier accord, figer les montants ensemble.** Le serveur verrouille la commande et le Pro, revérifie disponibilité et échéance, affecte le gagnant, enregistre le montant exact avec base, trajet, majoration et commission, puis ferme les autres offres dans la même transaction. Conserver le taux affiché au Pro avant son acceptation. À 15 000 CDF et 20 %, le client paie 15 000 CDF en espèces, la commission est de 3 000 CDF et le net est de 12 000 CDF. Mobile Money reste réservé à la recharge du wallet Pro. Une modification des paramètres Admin ou du trajet après attribution ne change pas ces montants.

## Un seul compte à rebours

Je recommande un **envoi simultané aux Pros éligibles affichés**, dans la limite actuelle de six, et une durée commune configurable. Je propose **45 secondes en pilote**. Le temps de réponse et le taux d’expiration permettront de régler la durée sans republier les applications. La production fonctionne encore en mode séquentiel, à 180/30 s.

- La confirmation réussie crée l’heure de départ et une échéance UTC en base. Chaque invitation porte cette même échéance. Le serveur renvoie également son heure courante. Les apps affichent la différence avec cette référence et utilisent une horloge monotone entre deux synchronisations.
- À 45 s au départ, un Pro qui reçoit le push 8 s plus tard voit environ **37 s**, comme le client à cet instant. La réception, le retour au premier plan et la reconnexion relisent la même échéance. Aucun événement ne repart de zéro. La validité du devis reste une règle interne avant commande. La seule minuterie de recherche visible commence à la confirmation.
- Un refus ferme seulement l’offre de ce Pro. Si tous refusent ou deviennent indisponibles, informer le client immédiatement et arrêter l’attente. À l’échéance, le serveur tranche. Si deux Pros acceptent ensemble, une seule attribution réussit. Si le client annule au même instant, les apps relisent l’état retenu par la transaction. Les invitations des perdants reçoivent « Demande déjà prise », sans pénalité.
- Après acceptation, le temps de réponse disparaît. L’heure d’arrivée estimée est une information distincte, qui peut varier avec le trajet. Garder l’annulation client gratuite avant le début et la règle de pénalité Pro après le délai de grâce applicable à la commande.

## Un déplacement crédible, même avec un réseau irrégulier

La matrice routière utilisée pour le prix renvoie distances et durées. Pour dessiner la route, demander après attribution un itinéraire entre les deux points avec sa ligne et sa durée. Faire cet appel côté serveur, pour la commande active. Le produit peut continuer à fonctionner lorsque le calcul d’itinéraire échoue. [Google Routes — calcul et tracé de l’itinéraire](https://developers.google.com/maps/documentation/routes/traffic_on_polylines)

Afficher le trajet prévu en couleur eREA et faire glisser le portrait **entre deux positions réellement reçues**. Abonner le client à sa commande et à ses coordonnées autorisées, avec une relecture de secours et une resynchronisation au réveil. Réutiliser les remontées GPS du Pro. Recalculer l’itinéraire lors d’un écart significatif confirmé, avec une fréquence plafonnée. Un nouvel itinéraire actualise l’arrivée estimée, sans modifier le prix.

En cas de perte de signal, figer le portrait au dernier point connu avec « Dernière position reçue il y a 45 s ». Si la route manque, conserver le point et la destination, rendre l’ETA indisponible et proposer d’ouvrir le guidage externe. Sur Android et iOS, tester le téléphone du Pro verrouillé pendant l’approche. Limiter le partage précis aux participants autorisés et à la phase de trajet. L’arrivée, l’annulation et la fin arrêtent le suivi d’approche. Le mode Live professionnel conserve sa propre règle de présence.

## Sons et animations

| Événement | Retour proposé |
|---|---|
| Changement de service, sélection d’un salon, estimation prête | Transition courte du panneau et légère vibration facultative à la sélection. Une carte explorée plusieurs fois reste calme. |
| Nouvelle offre Pro | Signature sonore reconnaissable, vibration et carte d’offre. Une alerte par offre et par appareil. Arrêt si refus, acceptation, retrait ou expiration. |
| Pro attribué | Son bref de confirmation côté client. Les autres portraits s’effacent pendant que le portrait retenu et le trajet apparaissent. |
| Arrivée | Son distinct et bannière accessible. Au salon, le libellé correspond à l’accueil du client. |
| Annulation, expiration ou clôture | Un retour bref et un message qui précise le résultat et l’action possible. Chaque événement rejoué après reconnexion est dédupliqué. |

Prévoir un réglage sons/vibrations dans chaque app, respecter les réglages du téléphone et toujours fournir l’équivalent visuel et vocal. Faire vibrer ou sonner chaque changement de seconde finirait par masquer l’arrivée d’une vraie offre. Viser des transitions de panneau de 180 à 250 ms et respecter la réduction des animations. Tester grands caractères, contraste des portraits, tap sur petit écran et lecture d’écran sans annoncer chaque seconde. Pour le push, traiter explicitement premier plan, arrière-plan et ouverture depuis la notification. Vérifier l’état de l’offre à l’ouverture et limiter sa durée de vie au délai restant. [Firebase — réception des messages sous Flutter](https://firebase.google.com/docs/cloud-messaging/flutter/receive-messages)

## Vérification du module Admin

| Vérification du 20 novembre | Résultat et action |
|---|---|
| Console et schéma | Les 12 tests Admin et le build de production local passent. La route publique `/settings` sert la console en HTTP 200. Les 21 versions de migration correspondent sur le projet Supabase de production. Les 81 sélections de colonnes des 11 catalogues Admin existent en base. En DEV, la connexion par le navigateur atteint l’étape MFA. Les écritures d’un opérateur connecté en AAL2 restent à tester en recette. |
| Validation KYC et promotion | Le journal de production contient une approbation KYC et une action de promotion sur les sept derniers jours. À la lecture, le bouton de promotion dispose du filtre SQL attendu. La promo est activée. Le seuil nominal vaut 15 000 CDF. |
| **Priorité 1 — Publication des paramètres** | La branche **settings** de la fonction en production contient encore un `UPDATE app_settings` sans clause `WHERE`. La branche **promo_live** a reçu sa correction séparément. Sous la protection qui avait déjà rejeté les mises à jour sans filtre, changer le rayon, le prix kilométrique ou les délais peut donc échouer. Prévoir une migration ciblée sur la ligne unique, puis vérifier sauvegarde, relecture et audit depuis l’interface. |
| **Priorité 1 — Ajustement wallet et promo** | Dans la fonction déployée, un ajustement qui laisse le solde sous le seuil coupe le Live même lorsque la promo est active. Cela peut faire disparaître un Pro de la carte alors qu’il satisfait la règle de lancement. Utiliser la même condition d’éligibilité dans les trois parcours et tester promo activée puis désactivée. |
| Paramètres et visibilité | La carte Admin juge la présence fraîche avec 120 s en dur. C’est la valeur actuelle, mais le serveur la rend configurable. Le panneau d’historique des paramètres filtre seulement `settings`, alors que la promo utilise `promo_live`. Afficher le seuil actif et les deux types de publications. Éviter qu’un brouillon de paramètres écrase ou masque une bascule de promotion. |
| Supervision des demandes | Dans la fiche commande, afficher mode, plafond accepté, prix attribué, commission, durée enregistrée et les étapes « candidats retenus → offres émises → réponse → attribution ». Distinguer refus, expiration, annulation client et absence de candidats. Marquer « reçue sur l’appareil » uniquement après accusé de l’app. L’accès au détail suit les rôles Support, Finance et Super admin. La fiche de commande actuelle permet la consultation. |

Les journaux et les contrôles de lecture permettent de confirmer certains succès et d’identifier ces défauts SQL. Ils ne valident pas l’ensemble des boutons en production. Les suites mobiles actuelles passent également : **106 tests** dans le projet Client, dont des écrans partagés Pro, et **9 tests** du package mobile commun. La synchronisation sur deux appareils et l’audibilité sur écran verrouillé demandent une recette physique du nouveau parcours.

## Ordre de livraison et critères de décision

**1. Fiabiliser la base et l’Admin.** Corriger les deux écarts prioritaires. Ajouter les instantanés par candidat, la confirmation idempotente, l’attribution simultanée et le diagnostic. Conserver le fonctionnement des anciennes commandes et APK par une version explicite du parcours. Une même demande garde sa version jusqu’à la fin.

**2. Livrer ensemble les parcours Client et Pro.** Carte continue, portraits, plafond, panneau Pro et échéance commune doivent évoluer ensemble. Dans l’Admin, présenter un seul délai pour les nouvelles demandes et conserver les délais historiques pour les anciennes. Aligner la FAQ, la landing, les CGU et la confidentialité avant activation : aujourd’hui les CGU annoncent un prix fixé avant confirmation. Le nouveau texte doit expliquer le plafond autorisé, le moment où le prix exact est fixé et la visibilité de la photo et des positions.

**3. Vérifier le trajet et les alertes sur le terrain.** Deux téléphones réels pour le parcours normal, puis deux Pros pour la concurrence. Démarrer par un service à Kinshasa. Suivre séparément les commandes sans offre, le temps de première réponse, les expirations, les positions périmées et les prestations terminées. Pour revenir à l’ancien envoi, appliquer le changement aux futures commandes uniquement.

| Essai de recette | Résultat exigé |
|---|---|
| Voir l’estimation, zoomer, revenir, perdre le réseau avant confirmation | Aucun Pro sollicité, aucune commande active, aucun compteur de recherche. Même ensemble pour portraits et prix. |
| Deux prix différents, un seul prix, zéro Pro, photo manquante | Bonne fourchette ou bon état vide, vignette de repli. Après acceptation, même montant sur les deux apps et dans l’Admin. |
| Double clic, confirmation dont la réponse réseau est perdue | Retrouver une seule commande et un seul lot d’offres. |
| Deux Pros acceptent ensemble, ou un Pro reçoit deux commandes | Une attribution par commande, une prestation active par Pro. Les autres offres se ferment proprement. |
| Téléphones décalés de deux minutes, notification retardée, retour d’arrière-plan | Même échéance serveur. Écart visuel cible ≤ 1 s après synchronisation. Aucune acceptation tardive ni deuxième son. |
| Domicile, trajet dévié, GPS coupé puis rétabli | Route et ETA évoluent, position périmée identifiable, prix inchangé. Aucune coordonnée privée fournie à un Pro non retenu. |
| Salon, fermeture ou indisponibilité avant confirmation | Seul le lieu choisi peut recevoir la demande. Prix sans frais de déplacement, guidage vers le bon salon, accueil cohérent sur les deux apps. |
| Recette Admin en AAL2 | Enregistrer puis relire rayon et durée, basculer la promo avec un brouillon ouvert, contrôler la présence après ajustement wallet, vérifier l’audit et les restrictions de rôle. |
| Prestation terminée, événement rejoué | Un paiement client en espèces, un débit de commission en CDF pour le Pro si elle est due, un seul événement de clôture et un montant concordant dans l’Admin. |

### Sources du projet

- Parcours Client et affichage du prix. [Carte d’estimation](../packages/erea_mobile/lib/src/features/client/pages/estimate_map_page.dart) · [Confirmation actuelle](../packages/erea_mobile/lib/src/features/client/pages/quote_page.dart)
- Sélection, prix et affectation. [Découverte](../supabase/functions/discover-providers/index.ts) · [Calcul routier](../supabase/functions/quote-order/index.ts) · [Candidats](../supabase/migrations/20261119213000_promo_aware_provider_search.sql) · [Devis et envoi](../supabase/migrations/20261119214500_checkout_and_dispatch_reliability.sql) · [Acceptation](../supabase/migrations/20261119220000_promo_offer_acceptance.sql)
- Présence et suivi. [Contrôleur mobile](../packages/erea_mobile/lib/src/controller.dart) · [Offre Pro](../packages/erea_mobile/lib/src/features/pro/pages/offer_overlay.dart) · [Suivi de commande](../packages/erea_mobile/lib/src/features/order/order_controller.dart) · [Carte](../packages/erea_mobile/lib/src/ui/widgets/erea_map.dart)
- Console et information publique. [Paramètres Admin](../apps/erea_admin/src/pages/SettingsPage.jsx) · [Carte Live Admin](../apps/erea_admin/src/pages/LivePage.jsx) · [CGU](../apps/erea_web/src/pages/CguPage.jsx) · [Confidentialité](../apps/erea_web/src/pages/PrivacyPage.jsx)
