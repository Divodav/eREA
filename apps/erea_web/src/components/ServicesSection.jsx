import React from 'react';
import { Eyebrow } from './ui';
import { SERVICES } from '../data/servicesData';

export default function ServicesSection() {
  return (
    <section id="services" className="border-b border-erea-line bg-white py-20 lg:py-28">
      <div className="shell">
        <header className="max-w-2xl">
          <Eyebrow>Prestations prévues</Eyebrow>
          <h2 className="display-lg mt-5">
            Trois services.
            <br />
            La même exigence.
          </h2>
          <p className="lead mt-5 max-w-xl">
            À l’ouverture, les prix de départ seront affichés et le montant final,
            déplacement compris, sera confirmé avant chaque réservation.
          </p>
        </header>

        <div className="mt-14 grid gap-12 sm:grid-cols-2 lg:grid-cols-3 lg:gap-8">
          {SERVICES.map((service) => (
            <article key={service.id} className="group">
              <div className="aspect-[4/3] overflow-hidden rounded-2xl bg-erea-sand">
                <img
                  src={service.image}
                  alt={service.alt}
                  className="h-full w-full object-cover transition-transform duration-700 ease-cubic group-hover:scale-[1.03]"
                  loading="lazy"
                />
              </div>

              <div className="mt-5 flex items-baseline justify-between gap-4">
                <h3 className="font-display text-xl font-bold text-erea-ink">
                  {service.title}
                </h3>
                <span className="shrink-0 text-xs font-semibold text-erea-muted">
                  {service.price}
                </span>
              </div>
              <p className="mt-2 max-w-sm text-sm leading-relaxed text-erea-muted">
                {service.description}
              </p>
            </article>
          ))}
        </div>
      </div>
    </section>
  );
}
