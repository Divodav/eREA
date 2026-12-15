# Décision — achats intégrés et paiements mobiles

## Modèle actuel eREA

- **eREA Client** met en relation le client avec un artisan ou un salon pour une prestation de beauté physique. Le client paie le professionnel en CDF à la fin de la prestation.
- **eREA Pro** permet au professionnel de recharger son wallet en CDF par Mobile Money. Le wallet sert aux commissions eREA liées aux prestations physiques; il ne donne pas accès à un abonnement numérique ni à des contenus premium.
- Les deux apps ne déclarent actuellement aucun abonnement, produit numérique, entitlement, paywall ni SDK d’achat intégré.

## Conséquence pour les stores

Le modèle en place conserve les paiements externes pour les prestations physiques. Apple prévoit cette exception pour les biens et services consommés hors de l’app et pour certains services entre personnes; Google Play exclut les paiements de biens et services physiques de Play Billing. Les règles sont décrites dans [App Review Guidelines 3.1.3(d–e)](https://developer.apple.com/app-store/review/guidelines/) et la [politique de paiement Google Play, section 3](https://support.google.com/googleplay/android-developer/answer/9858738?hl=fr).

La recharge Pro reste un flux Mobile Money du modèle métier eREA; elle ne doit jamais être présentée comme l’achat d’un abonnement ou d’une monnaie virtuelle donnant accès à des fonctions numériques.

## Règle si eREA ajoute un produit numérique

Avant d’activer un abonnement ou de déverrouiller une fonction numérique payante, traiter cela comme un nouveau produit et réévaluer les règles en vigueur des deux stores. L’implémentation devra alors utiliser StoreKit et Google Play Billing, éventuellement RevenueCat, vérifier les droits serveur par entitlement plutôt que par identifiant produit, proposer la restauration des achats, afficher prix/période/renouvellement/annulation et les liens légaux, puis synchroniser remboursements et renouvellements par notifications serveur.

## Facturation Pro : lien discret vers le web (15 décembre 2026)

Les deux comptes développeur (Apple et Google) sont **individuels**. Une app qui présente un portefeuille, un solde ou une recharge par Mobile Money risque d’être classée « service financier » : Apple (règle 5.1.1(ix)) et la déclaration des fonctionnalités financières de Google Play peuvent alors exiger un compte organisation. Ce n’est pas la règle de paiement qui bloque : les commissions portent sur des prestations physiques, exclues de l’achat intégré.

Décision, identique sur iOS et Android :

- L’app Pro parle d’un **compte de facturation** des commissions, jamais de wallet, solde, recharge, Mobile Money ni montant à payer.
- Une seule ligne **Profil › Espace prestataire › « Facturation et règlement — Gérer sur erea-app.com »** ouvre l’espace Pro web dans le navigateur externe, déjà connecté (`create-pro-portal-handoff`).
- Si le serveur refuse le passage en ligne faute de facturation à jour, l’app affiche « Votre compte de facturation doit être à jour pour recevoir des demandes. » avec le bouton « Gérer ma facturation ».
- Les notifications de recharge restent masquées dans l’app Pro ; les push en arrière-plan sont génériques (« Notification eREA »).
- Le drapeau de build `EREA_PRO_PLAY_NO_WALLET` est supprimé : une seule version des textes.
- L’espace web (`erea-app.com/espace-pro`) n’est pas soumis aux stores et garde le vocabulaire complet (recharge, Mobile Money).
- Garde-fou : `packages/erea_mobile/test/pro_screens_test.dart` échoue si l’accueil Pro affiche « wallet », « recharge », « solde », « Mobile Money » ou « portefeuille ».

### Déclarations stores

- **Google Play › Contenu de l’app › Fonctionnalités financières** : « Mon application ne propose aucune fonctionnalité financière ».
- **App Store Connect › Informations pour la vérification › Notes** (à coller, avec un compte Pro de démonstration) :

> eREA Pro is a scheduling tool for independent beauty professionals in Kinshasa (DRC). Customers book an in-person service (haircut, manicure, make-up) at home or in a salon and pay the professional in cash after the service. The app sells no digital content, subscription or in-app feature. The professional owes eREA a platform commission on each completed in-person service; this commission is settled outside the app, on our website (Profile › "Facturation et règlement" opens erea-app.com in the browser). This falls under guideline 3.1.3(e) (goods and services consumed outside of the app). The app itself does not accept payments, display balances or move money; billing is handled entirely on the website.
