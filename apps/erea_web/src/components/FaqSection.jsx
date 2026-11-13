import React, { useState } from 'react';
import { Link } from 'react-router-dom';
import { ArrowUpRight, ChevronDown, MessageCircle } from 'lucide-react';
import { FAQS } from '../data/faqData';
import { Eyebrow, Reveal } from './ui';

export default function FaqSection() {
  const [open, setOpen] = useState(0);

  return (
    <section id="faq" className="border-b border-erea-line bg-erea-paper py-20 lg:py-28">
      <div className="shell grid grid-cols-1 gap-12 lg:grid-cols-12 lg:gap-16">
        <div className="lg:col-span-4">
          <Reveal>
            <Eyebrow>Questions fréquentes</Eyebrow>
            <h2 className="display-lg mt-5">
              Les réponses
              <br />
              avant de réserver.
            </h2>
            <p className="lead mt-5 max-w-sm">
              Tarifs, déplacements, vérification des artisans, litiges : les
              règles sont les mêmes pour tout le monde, et elles sont écrites.
            </p>
          </Reveal>

          <Reveal delay={80}>
            <div className="mt-9 rounded-2xl border border-erea-line bg-white p-5">
              <p className="text-sm font-semibold text-erea-ink">
                Une situation non couverte ?
              </p>
              <p className="mt-2 text-xs leading-relaxed text-erea-muted">
                Les coordonnées de l’équipe seront ajoutées avant l’ouverture du service.
              </p>
              <Link
                to="/contact"
                className="mt-4 inline-flex items-center gap-2 text-xs font-semibold text-erea-ink hover:text-erea-ink/70"
              >
                <MessageCircle className="h-4 w-4" aria-hidden="true" />
                Voir la page contact
                <ArrowUpRight className="h-3.5 w-3.5" aria-hidden="true" />
              </Link>
            </div>
          </Reveal>
        </div>

        <div className="lg:col-span-8">
          <ul className="divide-y divide-erea-line border-y border-erea-line">
            {FAQS.map((faq, index) => {
              const expanded = open === index;
              return (
                <li key={faq.question}>
                  <button
                    type="button"
                    aria-expanded={expanded}
                    aria-controls={`faq-panel-${index}`}
                    id={`faq-trigger-${index}`}
                    onClick={() => setOpen(expanded ? -1 : index)}
                    className="flex w-full items-start justify-between gap-6 py-6 text-left"
                  >
                    <span className="flex flex-1 items-start gap-4">
                      <span className="mt-1 font-mono text-[10px] uppercase tracking-[0.12em] text-erea-muted">
                        {String(index + 1).padStart(2, '0')}
                      </span>
                      <span>
                        <span className="block text-[10px] font-semibold uppercase tracking-[0.14em] text-erea-muted">
                          {faq.category}
                        </span>
                        <span className="mt-1.5 block font-display text-[1.0625rem] font-bold leading-snug text-erea-ink">
                          {faq.question}
                        </span>
                      </span>
                    </span>
                    <span
                      className={`mt-1 grid h-8 w-8 shrink-0 place-items-center rounded-full border transition-colors duration-300 ${
                        expanded
                          ? 'border-erea-ink bg-erea-ink text-white'
                          : 'border-erea-line text-erea-ink'
                      }`}
                    >
                      <ChevronDown
                        className={`h-4 w-4 transition-transform duration-300 ${
                          expanded ? 'rotate-180' : ''
                        }`}
                        aria-hidden="true"
                      />
                    </span>
                  </button>
                  <div
                    id={`faq-panel-${index}`}
                    role="region"
                    aria-labelledby={`faq-trigger-${index}`}
                    className={`grid transition-all duration-300 ease-cubic ${
                      expanded ? 'grid-rows-[1fr] opacity-100' : 'grid-rows-[0fr] opacity-0'
                    }`}
                  >
                    <div className="overflow-hidden">
                      <p className="max-w-2xl pb-7 pl-8 text-[0.9375rem] leading-relaxed text-erea-muted">
                        {faq.answer}
                      </p>
                    </div>
                  </div>
                </li>
              );
            })}
          </ul>
        </div>
      </div>
    </section>
  );
}
