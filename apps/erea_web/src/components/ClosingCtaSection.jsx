import React from 'react';
import { ArrowRight, MessageCircle } from 'lucide-react';
import { Link } from 'react-router-dom';
import { Reveal } from './ui';

export default function ClosingCtaSection() {
  return (
    <section className="bg-erea-yellow">
      <div className="shell grid grid-cols-1 items-center gap-8 py-14 md:grid-cols-12 md:py-16">
        <div className="md:col-span-7">
          <Reveal>
            <p className="text-[11px] font-semibold uppercase tracking-[0.18em] text-erea-ink/60">
              Prêt quand vous l’êtes
            </p>
            <h2 className="display-md mt-4 max-w-xl !text-erea-ink">
              Un soin, un artisan vérifié, un prix fixé d’avance.
            </h2>
          </Reveal>
        </div>
        <div className="md:col-span-5 md:justify-self-end">
          <Reveal delay={80}>
            <div className="flex flex-col gap-3 sm:flex-row md:justify-end">
              <Link to="/#services" className="btn btn-dark">
                Voir les services
                <ArrowRight className="h-4 w-4" aria-hidden="true" />
              </Link>
              <a
                href="/contact"
                className="btn border border-erea-ink/25 text-erea-ink hover:bg-erea-ink/5"
              >
                <MessageCircle className="h-4 w-4" aria-hidden="true" />
                Contact
              </a>
            </div>
            <p className="mt-3 text-[11px] text-erea-ink/60 md:text-right">
              Prévisualisation : les réservations ouvriront après publication des applications.
            </p>
          </Reveal>
        </div>
      </div>
    </section>
  );
}
