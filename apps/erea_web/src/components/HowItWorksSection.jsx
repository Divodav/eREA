import React from 'react';
import { Eyebrow } from './ui';

const STEPS = [
  {
    number: '01',
    title: 'Choisir votre prestation',
    description:
      'Vous choisirez une coiffure homme, une manucure ou un maquillage, à domicile ou en salon.',
  },
  {
    number: '02',
    title: 'Recevoir un prix ferme',
    description:
      'Le tarif de la prestation et le déplacement seront confirmés avant validation. Un professionnel vérifié à proximité sera sollicité.',
  },
  {
    number: '03',
    title: 'Régler à la fin',
    description:
      'Vous réglerez le montant confirmé en espèces au professionnel. La commission eREA sera prélevée sur son wallet.',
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
          <Eyebrow>Fonctionnement prévu</Eyebrow>
          <h2 className="display-lg mt-5">Comment fonctionnera la réservation&nbsp;?</h2>
          <p className="lead mt-5 max-w-sm">
            Ce parcours sera disponible lorsque les réservations ouvriront.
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
