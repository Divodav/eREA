import React, { useEffect, useRef, useState } from 'react';
import { ArrowRight } from 'lucide-react';

/* Révélation douce au défilement (désactivée si mouvement réduit). */
export function Reveal({ children, delay = 0, className = '', as: Tag = 'div' }) {
  const ref = useRef(null);
  const [visible, setVisible] = useState(false);

  useEffect(() => {
    const node = ref.current;
    if (!node || typeof IntersectionObserver === 'undefined') {
      setVisible(true);
      return undefined;
    }
    const observer = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            setVisible(true);
            observer.disconnect();
          }
        });
      },
      { threshold: 0.01, rootMargin: '0px 0px 0px 0px' }
    );
    observer.observe(node);
    /* Filet de sécurité : le contenu ne doit jamais rester masqué
       (print, capture, navigateur sans IntersectionObserver). */
    const safety = window.setTimeout(() => setVisible(true), 1500);
    return () => {
      observer.disconnect();
      window.clearTimeout(safety);
    };
  }, []);

  return (
    <Tag
      ref={ref}
      className={`reveal ${visible ? 'is-visible' : ''} ${className}`.trim()}
      style={delay ? { transitionDelay: `${delay}ms` } : undefined}
    >
      {children}
    </Tag>
  );
}

export function Eyebrow({ children, dark = false, className = '' }) {
  return (
    <p className={`eyebrow ${dark ? 'eyebrow--dark' : ''} ${className}`.trim()}>
      {children}
    </p>
  );
}

export function SectionHeading({
  eyebrow,
  title,
  lead,
  aside,
  dark = false,
  className = '',
  titleClassName = '',
}) {
  return (
    <div
      className={`flex flex-col gap-8 md:flex-row md:items-end md:justify-between ${className}`.trim()}
    >
      <div className="max-w-2xl">
        {eyebrow ? <Eyebrow dark={dark}>{eyebrow}</Eyebrow> : null}
        <h2
          className={`display-lg mt-5 ${dark ? '!text-white' : ''} ${titleClassName}`.trim()}
        >
          {title}
        </h2>
        {lead ? (
          <p className={`lead mt-4 max-w-xl ${dark ? 'text-erea-mutedDark' : ''}`.trim()}>
            {lead}
          </p>
        ) : null}
      </div>
      {aside ? <div className="shrink-0">{aside}</div> : null}
    </div>
  );
}

export function ArrowLink({ href, children, dark = false, className = '' }) {
  return (
    <a
      href={href}
      className={`link-arrow ${dark ? '!text-white hover:!text-white/75' : ''} ${className}`.trim()}
    >
      <span>{children}</span>
      <ArrowRight className="h-4 w-4" aria-hidden="true" />
    </a>
  );
}

export function Meta({ label, value, dark = false }) {
  return (
    <div>
      <dt
        className={`text-[10px] font-semibold uppercase tracking-[0.16em] ${
          dark ? 'text-erea-mutedDark' : 'text-erea-muted'
        }`}
      >
        {label}
      </dt>
      <dd className={`mt-1.5 text-sm font-semibold ${dark ? 'text-white' : 'text-erea-ink'}`}>
        {value}
      </dd>
    </div>
  );
}

/* Petit utilitaire de mise en page : séparateur vertical fin. */
export function Rule({ dark = false, className = '' }) {
  return (
    <hr
      className={`border-0 border-t ${dark ? 'border-erea-lineDark' : 'border-erea-line'} ${className}`.trim()}
    />
  );
}
