import React from 'react';
import { Apple, Download, Smartphone } from 'lucide-react';

function officialStoreUrl(value, host) {
  if (!value?.trim()) return null;

  try {
    const url = new URL(value.trim());
    return url.protocol === 'https:' && url.hostname === host ? url.toString() : null;
  } catch {
    return null;
  }
}

const APPS = [
  {
    id: 'client',
    name: 'eREA Client',
    audience: 'Pour les clients',
    icon: Smartphone,
    accent: 'text-erea-yellow',
    description:
      'Retrouvez les informations sur le service et préparez votre compte client. L’ouverture des réservations sera annoncée sur eREA.',
    stores: [
      {
        label: 'Google Play',
        url: officialStoreUrl(
          import.meta.env.VITE_EREA_CLIENT_PLAY_STORE_URL,
          'play.google.com',
        ),
        icon: Smartphone,
      },
      {
        label: 'App Store',
        url: officialStoreUrl(
          import.meta.env.VITE_EREA_CLIENT_APP_STORE_URL,
          'apps.apple.com',
        ),
        icon: Apple,
      },
    ],
  },
  {
    id: 'pro',
    name: 'eREA Pro',
    audience: 'Pour les professionnels',
    icon: Smartphone,
    accent: 'text-emerald-400',
    description:
      'Préparez votre profil professionnel et votre dossier de vérification. La réception de demandes dépend de la validation et de l’ouverture du service.',
    stores: [
      {
        label: 'Google Play',
        url: officialStoreUrl(
          import.meta.env.VITE_EREA_PRO_PLAY_STORE_URL,
          'play.google.com',
        ),
        icon: Smartphone,
      },
      {
        label: 'App Store',
        url: officialStoreUrl(
          import.meta.env.VITE_EREA_PRO_APP_STORE_URL,
          'apps.apple.com',
        ),
        icon: Apple,
      },
    ],
  },
];

export default function DownloadSection() {
  const availableApps = APPS.map((app) => ({
    ...app,
    stores: app.stores.filter((store) => store.url),
  })).filter((app) => app.stores.length > 0);

  if (availableApps.length === 0) return null;

  return (
    <section id="telecharger" className="bg-erea-ink py-20 text-white">
      <div className="shell">
        <div className="mx-auto mb-10 max-w-2xl text-center">
          <p className="text-xs font-bold uppercase tracking-[0.18em] text-erea-yellow">
            Applications officielles
          </p>
          <h2 className="mt-3 font-display text-3xl font-black sm:text-4xl">
            Télécharger eREA
          </h2>
          <p className="mt-3 text-sm leading-relaxed text-white/70">
            Les téléchargements s’ouvrent uniquement depuis Google Play ou l’App Store.
          </p>
        </div>

        <div className="grid gap-5 md:grid-cols-2">
          {availableApps.map((app) => (
            <article
              key={app.id}
              className="rounded-3xl border border-white/10 bg-white/[0.04] p-7 sm:p-8"
            >
              <div className="flex items-center gap-3">
                <span className={`rounded-xl bg-white/10 p-3 ${app.accent}`}>
                  <app.icon className="h-5 w-5" aria-hidden="true" />
                </span>
                <div>
                  <p className="text-xs font-semibold uppercase tracking-wider text-white/60">
                    {app.audience}
                  </p>
                  <h3 className="font-display text-xl font-bold text-white">
                    {app.name}
                  </h3>
                </div>
              </div>

              <p className="mt-5 min-h-12 text-sm leading-relaxed text-white/70">
                {app.description}
              </p>

              <div className="mt-6 flex flex-wrap gap-3">
                {app.stores.map((store) => (
                  <a
                    key={store.label}
                    href={store.url}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="inline-flex min-h-11 items-center justify-center gap-2 rounded-xl bg-white px-4 py-3 text-sm font-bold text-erea-ink transition-colors hover:bg-erea-yellow"
                  >
                    <store.icon className="h-4 w-4" aria-hidden="true" />
                    <span>Voir sur {store.label}</span>
                    <Download className="h-4 w-4" aria-hidden="true" />
                  </a>
                ))}
              </div>
            </article>
          ))}
        </div>
      </div>
    </section>
  );
}
