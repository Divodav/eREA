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
          Pour les <strong>Prestataires eREA Pro</strong>, l’admission sur la plateforme
          est conditionnée par la validation stricte d’un dossier KYC comprenant :
        </p>
        <ul>
          <li>
            Une pièce d’identité officielle en cours de validité (Carte d’Électeur CENI,
            Passeport ou Permis de conduire) ;
          </li>
          <li>Un selfie de contrôle biométrique en temps réel ;</li>
          <li>
            L’attestation d’adresse de résidence ou de localisation du salon à Kinshasa ;
          </li>
          <li>La validation des compétences par l’équipe d’audit eREA.</li>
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
    title: 'Tarifs, double monnaie (CDF / USD) et commission',
    content: (
      <>
        <p>
          Les prix des prestations sont fixés de manière claire avant la confirmation de la
          commande. Conformément aux usages monétaires de la République Démocratique du
          Congo, les prix peuvent être affichés et réglés en{' '}
          <strong>Francs Congolais (CDF)</strong> ou en <strong>Dollars Américains (USD)</strong>.
        </p>
        <p>
          Une commission de service de <strong>20 %</strong> est prélevée par la plateforme
          sur le montant total de la prestation lors de sa validation. Le solde de{' '}
          <strong>80 %</strong> revient intégralement au professionnel prestataire.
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
        <p>Les règlements s’effectuent au choix de l’utilisateur :</p>
        <ul>
          <li>
            <strong>Mobile Money :</strong> intégration directe via M-Pesa, Orange Money,
            Airtel Money avec génération immédiate du reçu numérique.
          </li>
          <li>
            <strong>Espèces (Cash) :</strong> le client remet le montant convenu directement
            à l’artisan à la fin de la prestation, sans frais additionnels.
          </li>
        </ul>
      </>
    ),
  },
  {
    id: 'annulation',
    title: 'Politique d’annulation et dédommagements',
    content: (
      <>
        <p>
          L’annulation par le client est <strong>gratuite et sans pénalité</strong> si elle
          intervient dans les 5 minutes suivant la confirmation de la commande.
        </p>
        <p>
          Passé ce délai et si l’artisan s’est déjà mis en route vers le domicile du client,
          des frais forfaitaires de déplacement pourront être débités ou exigés lors de la
          prochaine réservation afin de dédommager le temps et les frais de transport
          engagés par le professionnel.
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
      updated="1er octobre 2026"
      version="2.1"
      readingMinutes={7}
      Icon={Scale}
      sections={SECTIONS}
      highlight={
        <div className="rounded-xl border border-erea-line bg-erea-paper p-5 sm:p-6">
          <p className="text-[10px] font-semibold uppercase tracking-[0.16em] text-erea-muted">
            L’essentiel en trois points
          </p>
          <dl className="mt-4 grid gap-4 sm:grid-cols-3">
            {[
              ['Intermédiation', 'eREA met en relation, les prestataires restent indépendants.'],
              ['20 % de commission', 'Prélevée sur la prestation validée, 80 % au professionnel.'],
              ['Prix verrouillé', 'Le total est figé avant la confirmation de la commande.'],
            ].map(([term, detail]) => (
              <div key={term}>
                <dt className="font-display text-[0.8125rem] font-bold text-erea-ink">{term}</dt>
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
