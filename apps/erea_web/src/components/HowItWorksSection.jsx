import React from 'react';
import { Banknote, Navigation, Search } from 'lucide-react';
import { Link } from 'react-router-dom';
import { ArrowLink, Eyebrow, Reveal } from './ui';

const STEPS = [
  {
    number: '01',
    icon: Search,
    title: 'Choisissez la prestation et le créneau',
    description:
      'Parcourez le catalogue, comparez les durées et les tarifs, puis indiquez votre commune, votre adresse et l’horaire souhaité.',
    detail: 'Moins de 30 secondes',
  },
  {
    number: '02',
    icon: Navigation,
    title: 'Un artisan proche accepte la demande',
    description:
      'Le moteur sollicite les professionnels disponibles autour de vous. Vous suivez son trajet en direct ; son numéro apparaît après acceptation.',
    detail: 'Recherche bornée à 8 km',
  },
  {
    number: '03',
    icon: Banknote,
    title: 'Le prix est garanti, le règlement est direct',
    description:
      'Le total (prestation + déplacement + éventuelle majoration de nuit) est figé avant validation. Vous réglez en cash ou Mobile Money à la fin du soin.',
    detail: 'Aucun frais caché',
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
          <Reveal>
            <Eyebrow>Fonctionnement</Eyebrow>
            <h2 className="display-lg mt-5">
              Trois étapes,
              <br />
              aucun appel à passer.
            </h2>
            <p className="lead mt-5 max-w-sm">
              De la sélection du soin au règlement, chaque étape est vérifiable
              dans l’application. Vous gardez la main jusqu’à la confirmation.
            </p>
            <div className="mt-8">
              <ArrowLink href="#couverture">Voir les communes couvertes</ArrowLink>
            </div>
          </Reveal>

          <Reveal delay={120}>
            <div className="mt-12 rounded-2xl border border-erea-line bg-white p-5">
              <p className="text-[11px] font-semibold uppercase tracking-[0.14em] text-erea-muted">
                Confidentialité
              </p>
              <p className="mt-3 text-sm leading-relaxed text-erea-body">
                Votre position exacte et votre numéro restent masqués tant qu’un
                artisan n’a pas accepté la mission. Le suivi s’arrête à la fin de
                la prestation.
              </p>
              <Link
                to="/confidentialite"
                className="mt-4 inline-flex text-xs font-semibold text-erea-ink underline decoration-erea-yellow decoration-2 underline-offset-4"
              >
                Lire la politique de confidentialité
              </Link>
            </div>
          </Reveal>
        </div>

        <div className="lg:col-span-8">
          <ol className="border-t border-erea-line">
            {STEPS.map((step, index) => {
              const Icon = step.icon;
              return (
                <Reveal key={step.number} delay={index * 80} as="li">
                  <div className="group grid grid-cols-[auto,1fr] gap-5 border-b border-erea-line py-8 sm:grid-cols-[auto,1fr,auto] sm:items-start sm:gap-8">
                    <span className="font-display text-sm font-extrabold tabular-nums text-erea-muted">
                      {step.number}
                    </span>
                    <div>
                      <h3 className="font-display text-xl font-bold leading-snug text-erea-ink">
                        {step.title}
                      </h3>
                      <p className="mt-3 max-w-xl text-[0.9375rem] leading-relaxed text-erea-muted">
                        {step.description}
                      </p>
                      <p className="mt-4 inline-flex items-center gap-2 text-[11px] font-semibold uppercase tracking-[0.12em] text-erea-ink">
                        <span className="h-1 w-1 bg-erea-yellow" />
                        {step.detail}
                      </p>
                    </div>
                    <span className="hidden h-12 w-12 place-items-center rounded-full border border-erea-line text-erea-ink transition-colors duration-300 group-hover:border-erea-yellow group-hover:bg-erea-yellow sm:grid">
                      <Icon className="h-5 w-5" aria-hidden="true" />
                    </span>
                  </div>
                </Reveal>
              );
            })}
          </ol>
        </div>
      </div>
    </section>
  );
}
