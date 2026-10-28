import React from 'react';
import { ShieldCheck, Scale, FileText, ArrowLeft } from 'lucide-react';
import { Link } from 'react-router-dom';

export default function CguPage() {
  return (
    <div className="py-16 bg-zinc-50 min-h-screen">
      <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8">
        
        {/* Breadcrumb / Back button */}
        <div className="mb-8">
          <Link
            to="/"
            className="inline-flex items-center gap-2 text-xs font-bold text-zinc-600 hover:text-black transition-colors"
          >
            <ArrowLeft className="w-4 h-4" />
            <span>Retour à l'accueil</span>
          </Link>
        </div>

        {/* Header */}
        <div className="bg-white rounded-3xl p-8 sm:p-12 border border-zinc-200 shadow-sm mb-10 space-y-4">
          <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-erea-yellow/20 text-erea-black text-xs font-bold uppercase tracking-wider">
            <Scale className="w-3.5 h-3.5" />
            Cadre Contractuel Officiel
          </div>
          <h1 className="font-display font-black text-3xl sm:text-4xl text-zinc-950">
            Conditions Générales d'Utilisation (CGU)
          </h1>
          <p className="text-xs sm:text-sm text-zinc-500">
            Dernière mise à jour : 1er octobre 2026 · Applicable sur l'ensemble de la République Démocratique du Congo.
          </p>
        </div>

        {/* Content Card */}
        <div className="bg-white rounded-3xl p-8 sm:p-12 border border-zinc-200 shadow-sm prose prose-zinc max-w-none text-sm text-zinc-700 leading-relaxed space-y-8">
          
          <section className="space-y-3">
            <h2 className="text-lg font-bold text-zinc-900 border-b border-zinc-100 pb-2">
              Article 1 · Objet et Rôle de la Plateforme eREA
            </h2>
            <p>
              La société <strong>eREA SARL</strong>, société à responsabilité limitée de droit congolais, immatriculée au RCCM de Kinshasa sous le numéro <strong>CD/KIN/RCCM/24-B-01429</strong>, édite et exploite la plateforme technologique eREA (applications mobiles et site internet).
            </p>
            <p>
              eREA agit exclusivement en qualité d’<strong>intermédiaire technologique</strong> mettant en relation des clients particuliers ou entreprises recherchant des prestations de soins et de beauté, avec des artisans indépendants ou salons partenaires dûment certifiés et inscrits sur la plateforme. Les prestataires exercent leur activité de manière autonome et indépendante.
            </p>
          </section>

          <section className="space-y-3">
            <h2 className="text-lg font-bold text-zinc-900 border-b border-zinc-100 pb-2">
              Article 2 · Inscription et Vérification d'Identité (KYC)
            </h2>
            <p>
              L’accès aux services est réservé aux personnes physiques majeures selon la législation de la RDC.
            </p>
            <p>
              Pour les <strong>Prestataires eREA Pro</strong>, l’admission sur la plateforme est conditionnée par la validation stricte d’un dossier KYC comprenant :
            </p>
            <ul className="list-disc pl-5 space-y-1">
              <li>Une pièce d'identité officielle en cours de validité (Carte d'Électeur CENI, Passeport ou Permis de conduire) ;</li>
              <li>Un selfie de contrôle biométrique en temps réel ;</li>
              <li>L’attestation d’adresse de résidence ou de localisation du salon à Kinshasa ;</li>
              <li>La validation des compétences par l'équipe d'audit eREA.</li>
            </ul>
          </section>

          <section className="space-y-3">
            <h2 className="text-lg font-bold text-zinc-900 border-b border-zinc-100 pb-2">
              Article 3 · Commandes, Modalités d'Intervention et Géolocalisation
            </h2>
            <p>
              Le client peut choisir d'effectuer une prestation selon deux modalités :
            </p>
            <ul className="list-disc pl-5 space-y-1">
              <li><strong>À Domicile :</strong> L'artisan se déplace à l'adresse indiquée par le client dans l'une des 24 communes de Kinshasa. Afin de protéger la vie privée du client, l'adresse exacte n'est transmise au pro qu'après l'acceptation formelle de la course.</li>
              <li><strong>En Salon :</strong> Le client se rend dans le salon partenaire certifié pour y recevoir son soin au créneau convenu.</li>
            </ul>
          </section>

          <section className="space-y-3">
            <h2 className="text-lg font-bold text-zinc-900 border-b border-zinc-100 pb-2">
              Article 4 · Tarifs, Double Monnaie (CDF / USD) et Commission
            </h2>
            <p>
              Les prix des prestations sont fixés de manière claire avant la confirmation de la commande. Conformément aux usages monétaires de la République Démocratique du Congo, les prix peuvent être affichés et réglés en <strong>Francs Congolais (CDF)</strong> ou en <strong>Dollars Américains (USD)</strong>.
            </p>
            <p>
              Une commission de service de <strong>20%</strong> est prélevée par la plateforme sur le montant total de la prestation lors de sa validation. Le solde de <strong>80%</strong> revient intégralement au professionnel prestataire.
            </p>
            <p>
              Une majoration tarifaire de nuit (22h00 - 06h00) peut être appliquée automatiquement pour garantir la sécurité et la rémunération équitable des déplacements nocturnes.
            </p>
          </section>

          <section className="space-y-3">
            <h2 className="text-lg font-bold text-zinc-900 border-b border-zinc-100 pb-2">
              Article 5 · Modalités de Règlement
            </h2>
            <p>
              Les règlements s'effectuent au choix de l'utilisateur :
            </p>
            <ul className="list-disc pl-5 space-y-1">
              <li><strong>Mobile Money :</strong> Intégration directe via M-Pesa, Orange Money, Airtel Money avec génération immédiate du reçu numérique.</li>
              <li><strong>Espèces (Cash) :</strong> Le client remet le montant convenu directement à l'artisan à la fin de la prestation, sans frais additionnels.</li>
            </ul>
          </section>

          <section className="space-y-3">
            <h2 className="text-lg font-bold text-zinc-900 border-b border-zinc-100 pb-2">
              Article 6 · Politique d'Annulation et Dédommagements
            </h2>
            <p>
              L’annulation par le client est <strong>gratuite et sans pénalité</strong> si elle intervient dans les 5 minutes suivant la confirmation de la commande.
            </p>
            <p>
              Passé ce délai et si l'artisan s'est déjà mis en route vers le domicile du client, des frais forfaitaires de déplacement pourront être débités ou exigés lors de la prochaine réservation afin de dédommager le temps et les frais de transport engagés par le professionnel.
            </p>
          </section>

          <section className="space-y-3">
            <h2 className="text-lg font-bold text-zinc-900 border-b border-zinc-100 pb-2">
              Article 7 · Règles de Conduite et Sécurité
            </h2>
            <p>
              Les utilisateurs (clients et prestataires) s’engagent à respecter les règles élémentaires de courtoisie, de sécurité et d'hygiène. Tout comportement inapproprié, harcèlement, vol ou tentative de fraude entraînera la radiation immédiate et définitive du compte de l'utilisateur, sans préjudice de poursuites judiciaires devant les instances compétentes de Kinshasa.
            </p>
          </section>

          <section className="space-y-3">
            <h2 className="text-lg font-bold text-zinc-900 border-b border-zinc-100 pb-2">
              Article 8 · Litiges et Droit Applicable
            </h2>
            <p>
              Les présentes CGU sont régies par le droit en vigueur en République Démocratique du Congo ainsi que les traités de l'OHADA. Tout différend relatif à l'interprétation ou à l'exécution fera l'objet d'une tentative de règlement amiable via le service client eREA. À défaut d'accord sous trente (30) jours, les tribunaux compétents du ressort de Kinshasa / Gombe seront seuls compétents.
            </p>
          </section>

        </div>

      </div>
    </div>
  );
}
