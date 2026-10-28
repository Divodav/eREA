import React from 'react';
import { Building2, Info, ArrowLeft } from 'lucide-react';
import { Link } from 'react-router-dom';

export default function LegalPage() {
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
          <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-zinc-100 text-zinc-800 text-xs font-bold uppercase tracking-wider">
            <Building2 className="w-3.5 h-3.5" />
            Mentions Légales & Registre
          </div>
          <h1 className="font-display font-black text-3xl sm:text-4xl text-zinc-950">
            Mentions Légales
          </h1>
          <p className="text-xs sm:text-sm text-zinc-500">
            Informations obligatoires relatives à la société éditrice de la plateforme eREA.
          </p>
        </div>

        {/* Content Card */}
        <div className="bg-white rounded-3xl p-8 sm:p-12 border border-zinc-200 shadow-sm prose prose-zinc max-w-none text-sm text-zinc-700 leading-relaxed space-y-8">
          
          <section className="space-y-3">
            <h2 className="text-lg font-bold text-zinc-900 border-b border-zinc-100 pb-2">
              1. Éditeur de la Plateforme
            </h2>
            <p>
              Le site web et les applications mobiles eREA sont édités par :
            </p>
            <div className="p-4 rounded-2xl bg-zinc-100/70 border border-zinc-200 text-xs sm:text-sm space-y-1.5 font-mono text-zinc-800">
              <p><strong>Dénomination sociale :</strong> eREA SARL</p>
              <p><strong>Forme juridique :</strong> Société à Responsabilité Limitée</p>
              <p><strong>Siège social :</strong> Immeuble Crown Tower, Boulevard du 30 Juin, Commune de la Gombe, Kinshasa, République Démocratique du Congo</p>
              <p><strong>RCCM :</strong> CD/KIN/RCCM/24-B-01429</p>
              <p><strong>Numéro Identification Nationale (ID Nat) :</strong> 01-G4700-N88129Q</p>
              <p><strong>Numéro Impôt (NIF) :</strong> A2418934L</p>
              <p><strong>E-mail de contact :</strong> contact@erea-app.com</p>
              <p><strong>Téléphone service client :</strong> +243 81 000 0000</p>
            </div>
          </section>

          <section className="space-y-3">
            <h2 className="text-lg font-bold text-zinc-900 border-b border-zinc-100 pb-2">
              2. Directeur de la Publication
            </h2>
            <p>
              Le Directeur de la publication de la plateforme eREA est le représentant légal de la société eREA SARL.
            </p>
          </section>

          <section className="space-y-3">
            <h2 className="text-lg font-bold text-zinc-900 border-b border-zinc-100 pb-2">
              3. Hébergement et Infrastructure Technique
            </h2>
            <p>
              Les applications eREA s'appuient sur une infrastructure internationale hautement sécurisée :
            </p>
            <ul className="list-disc pl-5 space-y-1">
              <li><strong>Hébergement Frontend & Web :</strong> Plateforme Cloud Edge mondiale avec réseau CDN sécurisé.</li>
              <li><strong>Backend et Base de Données :</strong> Supabase Inc. (PostgreSQL managé avec chiffrement AES-256 au repos, certificats TLS).</li>
              <li><strong>Passerelle FinTech :</strong> Système sécurisé de réconciliation bancaire et Mobile Money connecté aux opérateurs télécoms de la RDC.</li>
            </ul>
          </section>

          <section className="space-y-3">
            <h2 className="text-lg font-bold text-zinc-900 border-b border-zinc-100 pb-2">
              4. Propriété Intellectuelle
            </h2>
            <p>
              L’ensemble des éléments graphiques, marques, logos, visuels, maquettes logicielles et codes sources constitutifs de la plateforme eREA sont la propriété exclusive d'eREA SARL et sont protégés au titre des dispositions du droit de la propriété intellectuelle de l'OAPI et des conventions internationales.
            </p>
            <p>
              Toute reproduction, imitation, extraction ou utilisation non autorisée des composants d'eREA sans accord écrit préalable fera l'objet de poursuites judiciaires immédiates.
            </p>
          </section>

        </div>

      </div>
    </div>
  );
}
