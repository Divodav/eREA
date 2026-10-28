import React from 'react';
import { MapPin, Users, Clock, ShieldAlert } from 'lucide-react';
import { KINSHASA_COMMUNES } from '../data/communesData';

export default function KinshasaCoverageSection() {
  return (
    <section id="couverture" className="py-20 bg-zinc-50 border-t border-zinc-200">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        
        <div className="text-center max-w-3xl mx-auto space-y-4 mb-14">
          <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-erea-yellow/20 text-erea-black text-xs font-bold uppercase tracking-wider">
            <MapPin className="w-3.5 h-3.5 text-erea-black" />
            Couverture Géographique
          </div>
          <h2 className="font-display font-black text-3xl sm:text-4xl text-zinc-950 tracking-tight">
            Disponible dans les 24 communes de Kinshasa
          </h2>
          <p className="text-zinc-600 text-base">
            Que vous soyez à Gombe, Ma Campagne, Limete Résidentiel ou Bandalungwa, un artisan qualifié eREA se déplace chez vous rapidement.
          </p>
        </div>

        {/* Communes Grid */}
        <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-4 gap-4">
          {KINSHASA_COMMUNES.map((c) => (
            <div
              key={c.name}
              className="bg-white p-5 rounded-2xl border border-zinc-200 hover:border-yellow-400 hover:shadow-md transition-all flex flex-col justify-between"
            >
              <div>
                <div className="flex items-center justify-between gap-1 mb-2">
                  <span className="text-[10px] uppercase font-extrabold text-zinc-400 tracking-wider">
                    {c.zone}
                  </span>
                  <span className="inline-flex items-center gap-1 text-[11px] font-extrabold text-emerald-600 bg-emerald-50 px-2 py-0.5 rounded-full">
                    <span className="w-1.5 h-1.5 rounded-full bg-emerald-500 animate-pulse"></span>
                    Actif
                  </span>
                </div>
                <h4 className="font-display font-extrabold text-lg text-zinc-900">
                  {c.name}
                </h4>
              </div>

              <div className="pt-4 mt-4 border-t border-zinc-100 flex items-center justify-between text-xs text-zinc-500">
                <span className="flex items-center gap-1">
                  <Users className="w-3.5 h-3.5 text-zinc-400" />
                  <strong className="text-zinc-800">{c.activePros}</strong> pros
                </span>
                <span className="flex items-center gap-1">
                  <Clock className="w-3.5 h-3.5 text-zinc-400" />
                  ~{c.eta}
                </span>
              </div>
            </div>
          ))}
        </div>

        {/* Safety Note banner */}
        <div className="mt-10 p-5 rounded-2xl bg-amber-500/10 border border-amber-500/30 flex flex-col sm:flex-row items-center justify-between gap-4 text-xs sm:text-sm text-amber-950">
          <div className="flex items-center gap-3">
            <ShieldAlert className="w-5 h-5 text-amber-600 flex-shrink-0" />
            <span>
              <strong>Sécurité Géospatiale eREA :</strong> Les coordonnées GPS exactes des clients restent anonymisées et floutées jusqu'à ce que l'artisan accepte formellement la mission.
            </span>
          </div>
          <a
            href="#faq"
            className="font-bold underline text-amber-900 whitespace-nowrap hover:text-black"
          >
            En savoir plus
          </a>
        </div>

      </div>
    </section>
  );
}
