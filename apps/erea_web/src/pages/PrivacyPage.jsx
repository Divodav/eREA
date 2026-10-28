import React from 'react';
import { ShieldCheck, Lock, Eye, ArrowLeft } from 'lucide-react';
import { Link } from 'react-router-dom';

export default function PrivacyPage() {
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
          <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-emerald-500/10 text-emerald-700 text-xs font-bold uppercase tracking-wider">
            <ShieldCheck className="w-3.5 h-3.5 text-emerald-600" />
            Protection de vos Données Personnelles
          </div>
          <h1 className="font-display font-black text-3xl sm:text-4xl text-zinc-950">
            Politique de Confidentialité
          </h1>
          <p className="text-xs sm:text-sm text-zinc-500">
            Conforme à la législation sur les télécommunications et la protection de la vie privée en RDC.
          </p>
        </div>

        {/* Content Card */}
        <div className="bg-white rounded-3xl p-8 sm:p-12 border border-zinc-200 shadow-sm prose prose-zinc max-w-none text-sm text-zinc-700 leading-relaxed space-y-8">
          
          <section className="space-y-3">
            <h2 className="text-lg font-bold text-zinc-900 border-b border-zinc-100 pb-2">
              1. Engagement de Confidentialité
            </h2>
            <p>
              Chez <strong>eREA</strong>, la protection de vos données personnelles et de votre vie privée est une priorité absolue. Nous mettons en œuvre les normes technologiques les plus exigeantes afin de garantir que vos informations restent strictement confidentielles et protégées contre tout accès non autorisé.
            </p>
          </section>

          <section className="space-y-3">
            <h2 className="text-lg font-bold text-zinc-900 border-b border-zinc-100 pb-2">
              2. Données Collectées
            </h2>
            <p>Nous collectons uniquement les données strictement nécessaires au bon déroulement des prestations :</p>
            <ul className="list-disc pl-5 space-y-1">
              <li><strong>Données de profil :</strong> Nom complet, numéro de téléphone (utilisé pour l'authentification OTP et les notifications de course), photo de profil optionnelle.</li>
              <li><strong>Données de géolocalisation :</strong> Localisation approximative pour vous proposer les artisans les plus proches dans les 24 communes de Kinshasa.</li>
              <li><strong>Données transactionnelles :</strong> Détails des réservations, dates, montants, statut des paiements (Cash ou Mobile Money). Nous ne stockons aucun code secret USSD ou mot de passe de compte bancaire.</li>
              <li><strong>Dossier KYC pour les Professionnels :</strong> Copie de la pièce d’identité, selfie de vérification et adresse physique du salon le cas échéant.</li>
            </ul>
          </section>

          <section className="space-y-3">
            <h2 className="text-lg font-bold text-zinc-900 border-b border-zinc-100 pb-2">
              3. Protection Spécifique de la Géolocalisation
            </h2>
            <div className="p-4 rounded-2xl bg-amber-50 border border-amber-200 text-amber-900 text-xs sm:text-sm">
              <strong className="block mb-1">Système de floutage intelligent :</strong>
              Lorsqu'une demande de soin est diffusée auprès des artisans à proximité, l'adresse exacte et le numéro de téléphone du client sont masqués. L'artisan ne voit qu'un rayon indicatif de zone (ex: Gombe / Batetela). Les coordonnées précises ne sont révélées qu'une fois la course formellement acceptée par le pro.
            </div>
          </section>

          <section className="space-y-3">
            <h2 className="text-lg font-bold text-zinc-900 border-b border-zinc-100 pb-2">
              4. Sécurité et Chiffrement des Données
            </h2>
            <p>
              Toutes les communications entre vos applications eREA et nos serveurs sont chiffrées de bout en bout selon le protocole <strong>TLS 1.3 / HTTPS</strong>.
            </p>
            <p>
              Les bases de données sont hébergées sur une infrastructure certifiée ISO 27001 et SOC 2, avec application de politiques strictes de sécurité au niveau des lignes de données (<strong>Row Level Security - RLS</strong>). Aucun tiers non habilité ne peut accéder à vos informations.
            </p>
          </section>

          <section className="space-y-3">
            <h2 className="text-lg font-bold text-zinc-900 border-b border-zinc-100 pb-2">
              5. Vos Droits et Suppression de Compte
            </h2>
            <p>
              Conformément à la réglementation, vous disposez d'un droit permanent d'accès, de modification et de suppression totale de vos données personnelles.
            </p>
            <p>
              Vous pouvez à tout moment demander la suppression définitive de votre compte directement depuis les paramètres de votre application mobile eREA ou en écrivant à notre délégué à la protection des données à l'adresse : <strong>privacy@erea-app.com</strong>.
            </p>
          </section>

          <section className="space-y-3">
            <h2 className="text-lg font-bold text-zinc-900 border-b border-zinc-100 pb-2">
              6. Durée de Conservation
            </h2>
            <p>
              Les données de compte sont conservées tant que votre compte reste actif. Les historiques de factures et transactions financières sont archivés pour une durée de 5 ans conformément aux obligations comptables et fiscales de la RDC.
            </p>
          </section>

        </div>

      </div>
    </div>
  );
}
