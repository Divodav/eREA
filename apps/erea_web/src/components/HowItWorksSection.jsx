import React from 'react';
import { Eyebrow } from './ui';

const STEPS = [
  {
    number: '01',
    title: 'Choisissez votre prestation',
    description:
      'Coiffure homme, manucure ou maquillage, à domicile ou en salon.',
  },
  {
    number: '02',
    title: 'Recevez un prix ferme',
    description:
      'Le tarif de la prestation et le déplacement sont confirmés avant la validation. Un artisan vérifié à proximité est sollicité.',
  },
  {
    number: '03',
    title: 'Payez à la fin',
    description:
      'Réglez le montant confirmé en espèces à l’artisan. La commission eREA est prélevée sur son wallet.',
  },
];

export default function HowItWorksSection() {
  return (
    <section
      id="comment-ca-marche"
      className="border-b border-erea-line bg-erea-paper py-20 lg:py-28"
    >
      <div className="shell grid grid-cols-1 gap-12 lg:grid-cols-12 lg:gap-16">
        <div className="lg:col-span-4">
          <Eyebrow>Fonctionnement</Eyebrow>
          <h2 className="display-lg mt-5">Du choix au paiement, sans détour.</h2>
          <p className="lead mt-5 max-w-sm">
            Un artisan proche, un prix ferme, un règlement à la fin. Rien d’autre à gérer.
          </p>
        </div>

        <ol className="border-t border-erea-line lg:col-span-8">
          {STEPS.map((step) => (
            <li
              key={step.number}
              className="grid grid-cols-[2rem,1fr] gap-5 border-b border-erea-line py-8 sm:grid-cols-[3rem,1fr] sm:gap-8"
            >
              <span className="font-display text-xs font-bold tabular-nums text-erea-muted">
                {step.number}
              </span>
              <div>
                <h3 className="font-display text-xl font-bold leading-snug text-erea-ink">
                  {step.title}
                </h3>
                <p className="mt-3 max-w-xl text-[0.9375rem] leading-relaxed text-erea-muted">
                  {step.description}
                </p>
              </div>
            </li>
          ))}
        </ol>
      </div>
    </section>
  );
}
