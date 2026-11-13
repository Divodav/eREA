import React, { useEffect, useMemo, useRef, useState } from 'react';
import { Link } from 'react-router-dom';
import { ArrowLeft, ArrowUpRight, Clock3, FileText, Printer, ShieldCheck } from 'lucide-react';

const RELATED = [
  ['Conditions générales', '/cgu'],
  ['Confidentialité', '/confidentialite'],
  ['Mentions légales', '/mentions-legales'],
  ['Assistance', '/contact'],
];

function useActiveSection(ids) {
  const [active, setActive] = useState(ids[0] ?? '');

  useEffect(() => {
    if (!ids.length || typeof IntersectionObserver === 'undefined') return undefined;
    const observer = new IntersectionObserver(
      (entries) => {
        const visible = entries
          .filter((entry) => entry.isIntersecting)
          .sort((a, b) => a.boundingClientRect.top - b.boundingClientRect.top);
        if (visible[0]) setActive(visible[0].target.id);
      },
      { rootMargin: '-20% 0px -65% 0px', threshold: [0, 1] }
    );
    ids.forEach((id) => {
      const node = document.getElementById(id);
      if (node) observer.observe(node);
    });
    return () => observer.disconnect();
  }, [ids]);

  return active;
}

function ReadingProgress() {
  const [progress, setProgress] = useState(0);

  useEffect(() => {
    const onScroll = () => {
      const total = document.documentElement.scrollHeight - window.innerHeight;
      setProgress(total > 0 ? Math.min(100, (window.scrollY / total) * 100) : 0);
    };
    onScroll();
    window.addEventListener('scroll', onScroll, { passive: true });
    return () => window.removeEventListener('scroll', onScroll);
  }, []);

  return (
    <div className="fixed left-0 top-0 z-[60] h-[2px] w-full bg-transparent" aria-hidden="true">
      <div
        className="h-full bg-erea-yellow transition-[width] duration-150 ease-out"
        style={{ width: `${progress}%` }}
      />
    </div>
  );
}

export default function LegalLayout({
  eyebrow,
  title,
  intro,
  updated,
  version = '1.0',
  readingMinutes = 6,
  Icon = FileText,
  sections,
  contactNote,
  highlight,
  children,
}) {
  const ids = useMemo(() => sections.map((section) => section.id), [sections]);
  const active = useActiveSection(ids);
  const contentRef = useRef(null);

  return (
    <div className="bg-erea-paper">
      <ReadingProgress />

      <header className="border-b border-erea-line bg-erea-onyx text-white">
        <div className="shell py-10 lg:py-14">
          <Link
            to="/"
            className="inline-flex items-center gap-2 text-[11px] font-semibold uppercase tracking-[0.12em] text-white/50 transition-colors hover:text-white"
          >
            <ArrowLeft className="h-3.5 w-3.5" aria-hidden="true" />
            Retour à l’accueil
          </Link>

          <div className="mt-8 grid grid-cols-1 gap-8 lg:grid-cols-12">
            <div className="lg:col-span-8">
              <p className="inline-flex items-center gap-2 text-[11px] font-semibold uppercase tracking-[0.16em] text-erea-yellow">
                <Icon className="h-3.5 w-3.5" aria-hidden="true" />
                {eyebrow}
              </p>
              <h1 className="mt-4 max-w-3xl font-display text-[clamp(2rem,4.4vw,3.1rem)] font-extrabold leading-[1.04] tracking-tightest text-white">
                {title}
              </h1>
              {intro ? (
                <p className="mt-4 max-w-2xl text-[0.9375rem] leading-relaxed text-white/60">
                  {intro}
                </p>
              ) : null}
            </div>

            <div className="lg:col-span-4 lg:justify-self-end">
              <dl className="grid grid-cols-2 gap-x-6 gap-y-4 rounded-2xl border border-white/10 p-5 text-xs sm:grid-cols-2">
                <div>
                  <dt className="text-[10px] uppercase tracking-[0.14em] text-white/40">
                    Mise à jour
                  </dt>
                  <dd className="mt-1 font-semibold text-white">{updated}</dd>
                </div>
                <div>
                  <dt className="text-[10px] uppercase tracking-[0.14em] text-white/40">
                    Version
                  </dt>
                  <dd className="mt-1 font-semibold text-white">{version}</dd>
                </div>
                <div>
                  <dt className="text-[10px] uppercase tracking-[0.14em] text-white/40">
                    Lecture
                  </dt>
                  <dd className="mt-1 inline-flex items-center gap-1.5 font-semibold text-white">
                    <Clock3 className="h-3.5 w-3.5" aria-hidden="true" />
                    {readingMinutes} min
                  </dd>
                </div>
                <div className="flex items-end justify-start sm:justify-end">
                  <button
                    type="button"
                    onClick={() => window.print()}
                    className="no-print inline-flex items-center gap-1.5 rounded-lg border border-white/15 px-3 py-2 text-[11px] font-semibold text-white/70 transition-colors hover:border-white/40 hover:text-white"
                  >
                    <Printer className="h-3.5 w-3.5" aria-hidden="true" />
                    Imprimer
                  </button>
                </div>
              </dl>
            </div>
          </div>
        </div>
      </header>

      <div className="shell py-12 lg:py-16">
        <div className="grid grid-cols-1 gap-12 lg:grid-cols-12 lg:gap-14">
          <aside className="lg:col-span-4 xl:col-span-3">
            <div className="lg:sticky lg:top-28">
              <p className="text-[10px] font-semibold uppercase tracking-[0.16em] text-erea-muted">
                Sommaire
              </p>
              <nav aria-label="Sommaire du document" className="mt-4 border-t border-erea-line">
                <ol>
                  {sections.map((section, index) => {
                    const isActive = active === section.id;
                    return (
                      <li key={section.id} className="border-b border-erea-line">
                        <a
                          href={`#${section.id}`}
                          className={`flex items-start gap-3 py-3 text-[0.8125rem] leading-snug transition-colors ${
                            isActive
                              ? 'font-semibold text-erea-ink'
                              : 'text-erea-muted hover:text-erea-ink'
                          }`}
                        >
                          <span
                            className={`mt-0.5 font-mono text-[10px] ${
                              isActive ? 'text-erea-ink' : 'text-erea-muted/70'
                            }`}
                          >
                            {String(index + 1).padStart(2, '0')}
                          </span>
                          <span>{section.title}</span>
                          {isActive ? (
                            <span className="ml-auto mt-1.5 h-1 w-3 shrink-0 bg-erea-yellow" />
                          ) : null}
                        </a>
                      </li>
                    );
                  })}
                </ol>
              </nav>

              <div className="mt-8 rounded-xl border border-erea-line bg-white p-4">
                <p className="flex items-center gap-2 text-[11px] font-semibold text-erea-ink">
                  <ShieldCheck className="h-4 w-4" aria-hidden="true" />
                  Document opposable
                </p>
                <p className="mt-2 text-[11px] leading-relaxed text-erea-muted">
                  {contactNote ??
                    'Une question sur ce document ? Écrivez à contact@erea-app.com.'}
                </p>
                <Link
                  to="/contact"
                  className="mt-3 inline-flex items-center gap-1.5 text-[11px] font-semibold text-erea-ink hover:text-erea-muted"
                >
                  Contacter le support
                  <ArrowUpRight className="h-3 w-3" aria-hidden="true" />
                </Link>
              </div>
            </div>
          </aside>

          <article ref={contentRef} className="lg:col-span-8 xl:col-span-9">
            <div className="rounded-2xl border border-erea-line bg-white px-6 py-8 sm:px-10 sm:py-12">
              {highlight ? <div className="mb-10">{highlight}</div> : null}
              <div className="legal-prose">
                {sections.map((section, index) => (
                  <section
                    key={section.id}
                    id={section.id}
                    className={index === 0 ? '' : 'mt-12 border-t border-erea-line pt-10'}
                  >
                    <h2 className="flex items-baseline gap-3 font-display text-lg font-bold text-erea-ink">
                      <span className="font-mono text-[11px] font-normal text-erea-muted">
                        {String(index + 1).padStart(2, '0')}
                      </span>
                      <span>{section.title}</span>
                    </h2>
                    <div className="mt-4">{section.content}</div>
                  </section>
                ))}
              </div>

              {children}

              <footer className="mt-12 border-t border-erea-line pt-8">
                <p className="text-[11px] leading-relaxed text-erea-muted">
                  Dernière révision : {updated}. Les versions antérieures sont
                  archivées et communicables sur demande écrite à
                  contact@erea-app.com. En cas de divergence entre la version
                  française et une traduction, la version française prévaut.
                </p>
                <nav aria-label="Autres documents" className="mt-5 flex flex-wrap gap-x-5 gap-y-2">
                  {RELATED.map(([label, href]) => (
                    <Link
                      key={href}
                      to={href}
                      className="text-[11px] font-semibold text-erea-ink underline decoration-erea-yellow decoration-2 underline-offset-4 hover:decoration-erea-ink"
                    >
                      {label}
                    </Link>
                  ))}
                </nav>
              </footer>
            </div>
          </article>
        </div>
      </div>
    </div>
  );
}
