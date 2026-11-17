import React from 'react';
import { Eyebrow } from './ui';

const FACTS = [
  ['Commission', '20 % actuellement · ajustable'],
  ['Wallet', 'M-Pesa · Orange · Airtel · Afrimoney'],
  ['Vérification', 'Dossier KYC en 3 pièces'],
];

export default function ProBannerSection() {
  return (
    <section id="devenir-pro" className="bg-erea-onyx py-20 text-white lg:py-28">
      <div className="shell grid grid-cols-1 gap-12 lg:grid-cols-12 lg:gap-16">
        <div className="lg:col-span-7">
          <Eyebrow dark>Espace professionnels · ouverture à venir</Eyebrow>
          <h2 className="display-lg mt-5 !text-white">
            Votre talent,
            <br />
            <span className="text-erea-yellow">vos conditions.</span>
          </h2>
          <p className="mt-6 max-w-xl text-[0.9375rem] leading-relaxed text-white/65">
            À l’ouverture, les professionnels pourront recevoir des demandes proches,
            fixer leurs tarifs et gérer leur agenda. Le taux de commission en vigueur est
            actuellement de 20 % et peut être ajusté par l’équipe eREA. Chaque offre indique
            dans l’application le taux, le montant de commission et le net estimé avant
            acceptation; la commission est débitée du wallet après la prestation.
          </p>
        </div>

        <dl className="divide-y divide-white/10 self-center border-y border-white/10 lg:col-span-5">
          {FACTS.map(([label, value]) => (
            <div key={label} className="flex items-baseline justify-between gap-8 py-6">
              <dt className="text-[10px] font-semibold uppercase tracking-caps text-white/40">
                {label}
              </dt>
              <dd className="text-right text-sm font-semibold text-white">{value}</dd>
            </div>
          ))}
        </dl>
      </div>
    </section>
  );
}
