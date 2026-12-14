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
