import React from 'react';
import { Eyebrow } from './ui';

const FACTS = [
  ['Commission', '20 % par prestation'],
  ['Wallet', 'M-Pesa · Orange · Airtel · Afrimoney'],
  ['Vérification', 'Dossier KYC en 3 pièces'],
];

export default function ProBannerSection() {
  return (
    <section id="devenir-pro" className="bg-erea-onyx py-20 text-white lg:py-28">
      <div className="shell grid grid-cols-1 gap-12 lg:grid-cols-12 lg:gap-16">
        <div className="lg:col-span-7">
          <Eyebrow dark>Espace professionnels</Eyebrow>
          <h2 className="display-lg mt-5 !text-white">
            Votre talent,
            <br />
            <span className="text-erea-yellow">vos conditions.</span>
          </h2>
          <p className="mt-6 max-w-xl text-[0.9375rem] leading-relaxed text-white/65">
            Recevez des demandes proches de vous, fixez vos tarifs et gardez la main sur
            votre agenda. eREA prélève une commission de 20 % sur chaque prestation,
            réglée depuis votre wallet rechargé par Mobile Money.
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
