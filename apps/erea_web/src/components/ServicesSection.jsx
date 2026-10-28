import React, { useState } from 'react';
import { Clock, Home, Store, ArrowRight, Sparkles } from 'lucide-react';
import { SERVICES_CATEGORIES, FEATURED_SERVICES } from '../data/servicesData';

export default function ServicesSection() {
  const [selectedCat, setSelectedCat] = useState('all');
  const [currency, setCurrency] = useState('CDF'); // CDF or USD

  const filteredServices = selectedCat === 'all'
    ? FEATURED_SERVICES
    : FEATURED_SERVICES.filter(s => s.category === selectedCat);

  return (
    <section id="services" className="py-20 bg-white border-t border-zinc-200">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        
        {/* Header */}
        <div className="flex flex-col md:flex-row md:items-end justify-between gap-6 mb-12">
          <div className="space-y-3 max-w-2xl">
            <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-zinc-100 text-zinc-800 text-xs font-bold tracking-wide">
              <Sparkles className="w-3.5 h-3.5 text-erea-yellow" />
              Catalogue Soins & Coiffure
            </div>
            <h2 className="font-display font-black text-3xl sm:text-4xl text-zinc-950 tracking-tight">
              Prestations populaires à Kinshasa
            </h2>
            <p className="text-zinc-600 text-base">
              Tarifs transparents, sans mauvaise surprise. Choisissez d'être servi chez vous ou réservez votre fauteuil dans un salon partenaire certifié.
            </p>
          </div>

          {/* Currency Toggle */}
          <div className="inline-flex items-center p-1 rounded-2xl bg-zinc-100 border border-zinc-200 self-start md:self-end">
            <button
              onClick={() => setCurrency('CDF')}
              className={`px-4 py-2 rounded-xl text-xs font-bold transition-all ${
                currency === 'CDF'
                  ? 'bg-erea-yellow text-erea-black shadow-sm'
                  : 'text-zinc-600 hover:text-black'
              }`}
            >
              Franc Congolais (CDF)
            </button>
            <button
              onClick={() => setCurrency('USD')}
              className={`px-4 py-2 rounded-xl text-xs font-bold transition-all ${
                currency === 'USD'
                  ? 'bg-erea-yellow text-erea-black shadow-sm'
                  : 'text-zinc-600 hover:text-black'
              }`}
            >
              Dollar ($ USD)
            </button>
          </div>
        </div>

        {/* Category Pills */}
        <div className="flex items-center gap-2 overflow-x-auto pb-4 scrollbar-none mb-8">
          {SERVICES_CATEGORIES.map((cat) => (
            <button
              key={cat.id}
              onClick={() => setSelectedCat(cat.id)}
              className={`px-5 py-2.5 rounded-full text-xs font-bold whitespace-nowrap transition-all ${
                selectedCat === cat.id
                  ? 'bg-zinc-950 text-white shadow-md'
                  : 'bg-zinc-100 text-zinc-700 hover:bg-zinc-200'
              }`}
            >
              {cat.label}
            </button>
          ))}
        </div>

        {/* Services Grid */}
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
          {filteredServices.map((service) => (
            <div
              key={service.id}
              className="group rounded-3xl bg-zinc-50 border border-zinc-200/80 p-6 flex flex-col justify-between hover:border-yellow-400 hover:shadow-xl hover:shadow-yellow-500/5 transition-all"
            >
              <div className="space-y-4">
                {/* Top Badge & Modalities */}
                <div className="flex items-center justify-between gap-2">
                  <span className="px-3 py-1 rounded-full bg-erea-yellow/20 text-erea-black text-[11px] font-extrabold">
                    {service.tag}
                  </span>
                  <div className="flex items-center gap-1.5 text-zinc-500 text-xs font-semibold">
                    <Clock className="w-3.5 h-3.5" />
                    <span>{service.duration}</span>
                  </div>
                </div>

                {/* Title & Description */}
                <div>
                  <h3 className="font-display font-extrabold text-xl text-zinc-950 group-hover:text-black transition-colors">
                    {service.title}
                  </h3>
                  <p className="mt-2 text-xs text-zinc-600 leading-relaxed">
                    {service.description}
                  </p>
                </div>

                {/* Modalities icons */}
                <div className="flex items-center gap-2 pt-1">
                  {service.modalities.includes('Domicile') && (
                    <span className="inline-flex items-center gap-1 text-[11px] font-bold text-zinc-700 bg-white border border-zinc-200 px-2.5 py-1 rounded-lg">
                      <Home className="w-3 h-3 text-emerald-600" />
                      Domicile
                    </span>
                  )}
                  {service.modalities.includes('En Salon') && (
                    <span className="inline-flex items-center gap-1 text-[11px] font-bold text-zinc-700 bg-white border border-zinc-200 px-2.5 py-1 rounded-lg">
                      <Store className="w-3 h-3 text-amber-600" />
                      Salon
                    </span>
                  )}
                </div>
              </div>

              {/* Bottom Price & Action */}
              <div className="pt-6 mt-6 border-t border-zinc-200/80 flex items-center justify-between">
                <div>
                  <span className="text-[10px] uppercase font-bold text-zinc-400 block">À partir de</span>
                  <span className="font-display font-black text-2xl text-zinc-950">
                    {currency === 'CDF'
                      ? `${service.priceCdf.toLocaleString()} FC`
                      : `$${service.priceUsd.toFixed(2)}`}
                  </span>
                </div>

                <a
                  href={`https://wa.me/243810000000?text=Bonjour%20eREA%2C%20je%20souhaite%20r%C3%A9server%20la%20prestation%20%3A%20${encodeURIComponent(service.title)}`}
                  target="_blank"
                  rel="noopener noreferrer"
                  className="inline-flex items-center gap-2 px-4 py-2.5 rounded-xl bg-erea-yellow hover:bg-erea-yellowHover text-erea-black font-extrabold text-xs shadow-sm transition-all"
                >
                  <span>Réserver</span>
                  <ArrowRight className="w-3.5 h-3.5" />
                </a>
              </div>
            </div>
          ))}
        </div>

      </div>
    </section>
  );
}
