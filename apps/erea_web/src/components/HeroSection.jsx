import React from 'react';
import { ArrowRight } from 'lucide-react';
import { Eyebrow } from './ui';

const FACTS = [
  'Lancement en préparation',
  'Professionnels vérifiés avant l’ouverture',
  'Paiement prévu en espèces',
];

export default function HeroSection() {
  return (
    <section className="border-b border-erea-line bg-erea-paper">
      <div className="shell grid grid-cols-1 gap-14 pb-16 pt-12 lg:grid-cols-12 lg:items-center lg:gap-10 lg:pb-24 lg:pt-20">
        <div className="lg:col-span-6">
          <Eyebrow>Pré-lancement · Kinshasa</Eyebrow>

          <div
            role="status"
            className="mt-5 max-w-xl rounded-xl border border-amber-200 bg-amber-50 p-4 text-sm text-amber-950"
          >
            <p className="font-semibold">Les réservations ne sont pas encore ouvertes.</p>
            <p className="mt-1 leading-relaxed">
              Nous préparons le lancement du service à Kinshasa. Aucune réservation ne peut
              être effectuée pour le moment.
            </p>
          </div>

          <h1 className="display-xl mt-6">
            Votre beauté,
            <br />
            <span className="marker">sans détour.</span>
          </h1>

          <p className="lead mt-7 max-w-md">
            eREA prépare un service de coiffure homme, manucure et maquillage, à domicile ou
            en salon. Les professionnels seront vérifiés avant l’ouverture.
          </p>

          <div className="mt-9 flex flex-wrap items-center gap-x-8 gap-y-4">
            <a href="#services" className="btn btn-primary">
              Voir les prestations prévues
              <ArrowRight className="h-4 w-4" aria-hidden="true" />
            </a>
            <a href="#devenir-pro" className="link-arrow">
              Découvrir eREA Pro
              <ArrowRight className="h-4 w-4" aria-hidden="true" />
            </a>
          </div>

          <ul className="mt-12 grid gap-3 border-t border-erea-line pt-6 text-xs text-erea-muted sm:grid-cols-3 sm:gap-5">
            {FACTS.map((fact) => (
              <li key={fact} className="flex items-start gap-2">
                <span className="mt-[0.45em] h-1 w-1 shrink-0 bg-erea-yellow" aria-hidden="true" />
                {fact}
              </li>
            ))}
          </ul>
        </div>

        <div className="lg:col-span-6">
          <figure className="relative mx-auto w-full max-w-[460px] lg:ml-auto lg:mr-0">
            <div className="overflow-hidden rounded-[1.5rem] bg-erea-sand">
              <img
                src="/services/manucure.jpg"
                alt="Une main aux ongles soignés, manucure professionnelle à Kinshasa."
                className="h-[420px] w-full object-cover sm:h-[520px]"
                loading="eager"
              />
            </div>
            <figcaption className="mt-4 flex items-baseline justify-between gap-4 text-[10px] font-semibold uppercase tracking-caps text-erea-muted">
              <span>Manucure</span>
              <span>À domicile ou en salon</span>
            </figcaption>
          </figure>
        </div>
      </div>
    </section>
  );
}
