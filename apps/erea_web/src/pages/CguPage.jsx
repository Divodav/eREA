import React from 'react';
import { Scale } from 'lucide-react';
import LegalLayout from '../components/LegalLayout';

const SECTIONS = [
  {
    id: 'objet',
    title: 'Objet et rôle de la plateforme eREA',
    content: (
      <>
        <p>
          La société <strong>eREA SARL</strong>, société à responsabilité limitée de droit
          congolais, immatriculée au RCCM de Kinshasa sous le numéro{' '}
          <strong>CD/KIN/RCCM/24-B-01429</strong>, édite et exploite la plateforme
          technologique eREA (applications mobiles et site internet).
        </p>
        <p>
          eREA agit exclusivement en qualité d’<strong>intermédiaire technologique</strong>{' '}
          mettant en relation des clients particuliers ou entreprises recherchant des
          prestations de soins et de beauté, avec des artisans indépendants ou salons
          partenaires dûment certifiés et inscrits sur la plateforme. Les prestataires
          exercent leur activité de manière autonome et indépendante.
        </p>
      </>
    ),
  },
  {
    id: 'inscription-kyc',
    title: 'Inscription et vérification d’identité (KYC)',
    content: (
      <>
        <p>
          L’accès aux services est réservé aux personnes physiques majeures selon la
          législation de la RDC.
        </p>
        <p>
          Pour les <strong>Prestataires eREA Pro</strong>, l’accès au mode Live est
          conditionné à l’approbation du dossier d’identité par l’équipe eREA. Le dossier
          comprend une pièce parmi les documents admis, son recto et son verso, ainsi qu’un
          selfie de vérification :
        </p>
        <ul>
          <li>
            Carte d’électeur CENI, passeport ou carte nationale d’identité ;
          </li>
          <li>Les images du recto et du verso de la pièce choisie ;</li>
          <li>Un selfie de vérification pris depuis l’application eREA Pro.</li>
        </ul>
      </>
    ),
  },
  {
    id: 'commandes',
    title: 'Commandes, modalités d’intervention et géolocalisation',
    content: (
      <>
        <p>Le client peut choisir d’effectuer une prestation selon deux modalités :</p>
        <ul>
          <li>
            <strong>À Domicile :</strong> l’artisan se déplace à l’adresse indiquée par le
            client dans l’une des 24 communes de Kinshasa. Afin de protéger la vie privée du
            client, l’adresse exacte n’est transmise au pro qu’après l’acceptation formelle
            de la course.
          </li>
          <li>
            <strong>En Salon :</strong> le client se rend dans le salon partenaire certifié
            pour y recevoir son soin au créneau convenu.
          </li>
        </ul>
      </>
    ),
  },
  {
    id: 'tarifs',
    title: 'Tarifs en francs congolais (CDF) et commission',
    content: (
      <>
        <p>
          Le tarif de chaque prestation est fixé par eREA et identique quel que soit le
          professionnel. Le client paie ce tarif, plus les frais de déplacement et
          l’éventuelle majoration de nuit, selon un montant affiché avant la confirmation
          de la commande. Tous les prix, frais, pénalités et commissions eREA sont établis et
          affichés exclusivement en <strong>Francs Congolais (CDF)</strong>.
        </p>
        <p>
          Le taux de commission eREA est configurable par l’équipe et s’applique aux nouveaux
          devis; il est actuellement de <strong>20 %</strong>. Avant d’accepter une demande,
          le professionnel voit dans eREA Pro le taux et le montant associés à cette offre,
          ainsi que son net estimé après commission. Le devis conserve le taux et le montant
          affichés pour toute la commande.
        </p>
        <p>
          Une majoration tarifaire de nuit (22 h 00 – 06 h 00) peut être appliquée
          automatiquement pour garantir la sécurité et la rémunération équitable des
          déplacements nocturnes.
        </p>
      </>
    ),
  },
  {
    id: 'reglement',
    title: 'Modalités de règlement',
    content: (
      <>
        <p>
          Le client règle le montant total confirmé en espèces directement au professionnel,
          à la fin de la prestation. Le paiement d’une commande par Mobile Money n’est pas
          disponible.
        </p>
        <p>
          Le Mobile Money sert aux professionnels eREA Pro pour recharger leur portefeuille.
          La commission eREA est ensuite prélevée sur ce portefeuille lorsque la prestation
          est terminée.
        </p>
      </>
    ),
  },
  {
    id: 'wallet-pro',
    title: 'Portefeuille eREA Pro et gestion des commissions',
    content: (
      <>
        <p>
          Chaque professionnel eREA Pro dispose d’un compte portefeuille numérique au sein de
          l’application lui permettant de gérer son solde d’activité.
        </p>
        <p>
          Pour continuer à recevoir et accepter des commandes de clients, l’artisan doit
          maintenir un solde positif suffisant, rechargé facilement par Mobile Money
          (M-Pesa, Orange Money, Airtel Money).
        </p>
        <p>
          Lorsqu’une prestation payée en espèces est terminée et validée par le client, la
          commission prévue au devis est automatiquement déduite du portefeuille du
          prestataire. Le taux actuellement en vigueur est de 20 %; l’équipe peut le modifier
          pour les nouveaux devis. Les offres déjà créées gardent leur taux et leur montant
          de commission.
        </p>
      </>
    ),
  },
  {
    id: 'annulation',
    title: 'Politique d’annulation et pénalités',
    content: (
      <>
        <p>
          Le client peut annuler sans frais tant que le professionnel n’a pas commencé la
          prestation. Dès que la prestation est en cours, l’annulation depuis l’application
          n’est plus possible; le client doit contacter le support.
        </p>
        <p>
          Le professionnel peut annuler avant le début de la prestation. S’il annule après le
          délai de grâce applicable à la commande, une pénalité configurée selon la devise
          peut être prélevée sur son wallet et son score de fiabilité diminue de 5 points.
          Le délai commence à l’acceptation de la commande; il est actuellement de 180 secondes
          en production. Les paramètres applicables sont enregistrés avec le devis et le
          montant applicable est affiché dans l’application avant la confirmation de
          l’annulation.
        </p>
      </>
    ),
  },
  {
    id: 'conduite',
    title: 'Règles de conduite et sécurité',
    content: (
      <p>
        Les utilisateurs (clients et prestataires) s’engagent à respecter les règles
        élémentaires de courtoisie, de sécurité et d’hygiène. Tout comportement inapproprié,
        harcèlement, vol ou tentative de fraude entraînera la radiation immédiate et
        définitive du compte de l’utilisateur, sans préjudice de poursuites judiciaires
        devant les instances compétentes de Kinshasa.
      </p>
    ),
  },
  {
    id: 'litiges',
    title: 'Litiges et droit applicable',
    content: (
      <p>
        Les présentes CGU sont régies par le droit en vigueur en République Démocratique du
        Congo ainsi que les traités de l’OHADA. Tout différend relatif à l’interprétation ou
        à l’exécution fera l’objet d’une tentative de règlement amiable via le service
        client eREA. À défaut d’accord sous trente (30) jours, les tribunaux compétents du
        ressort de Kinshasa / Gombe seront seuls compétents.
      </p>
    ),
  },
];

export default function CguPage() {
  return (
    <LegalLayout
      eyebrow="Cadre contractuel"
      title="Conditions générales d’utilisation"
      intro="Les règles qui encadrent l’usage de la plateforme eREA par les clients, les artisans et les salons partenaires à Kinshasa."
      updated="17 novembre 2026"
      version="2.4"
      readingMinutes={7}
      Icon={Scale}
      sections={SECTIONS}
      highlight={
        <div className="rounded-xl border border-erea-line bg-erea-paper p-5 sm:p-6">
          <p className="text-xs font-semibold uppercase tracking-[0.16em] text-erea-muted">
            L’essentiel en trois points
          </p>
          <dl className="mt-4 grid gap-4 sm:grid-cols-3">
            {[
              ['Intermédiation', 'eREA met en relation, les prestataires restent indépendants.'],
              [
                'Commission actuelle : 20 %',
                'Taux ajustable; taux et montant sont affichés au Pro avant acceptation.',
              ],
              ['Prix verrouillé', 'Le total est figé avant la confirmation de la commande.'],
            ].map(([term, detail]) => (
              <div key={term}>
                <dt className="font-display text-sm font-bold text-erea-ink">{term}</dt>
                <dd className="mt-1 text-xs leading-relaxed text-erea-muted">{detail}</dd>
              </div>
            ))}
          </dl>
        </div>
      }
      contactNote="Une clause à clarifier ? Le service juridique répond par écrit sous 5 jours ouvrés."
    />
  );
}
