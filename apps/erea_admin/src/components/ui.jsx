import React, {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useId,
  useMemo,
  useRef,
  useState,
} from 'react';
import {
  Check,
  CheckCircle2,
  ChevronLeft,
  ChevronRight,
  CircleAlert,
  Copy,
  Inbox,
  X,
} from 'lucide-react';
import { actionLabels, labels } from '../backend.js';
import {
  date,
  formatPhone,
  maskCoord,
  maskName,
  maskPhone,
  money,
  percent,
  relativeTime,
  sanitizeCurrencyHistory,
  dateOnly,
  timeOnly,
} from '../format.js';
import { masksPii } from '../capabilities.js';

/* ------------------------------------------------------------------ */
/* Boutons                                                             */
/* ------------------------------------------------------------------ */

export function Button({
  variant = 'secondary',
  size,
  icon: Icon,
  loading = false,
  block = false,
  children,
  className = '',
  ...props
}) {
  const classes = [
    'btn',
    `btn-${variant}`,
    size ? `btn-${size}` : '',
    block ? 'btn-block' : '',
    className,
  ]
    .filter(Boolean)
    .join(' ');
  return (
    <button className={classes} disabled={props.disabled || loading} {...props}>
      {loading ? <span className="spinner" aria-hidden="true" /> : null}
      {!loading && Icon ? <Icon size={14} aria-hidden="true" /> : null}
      {children}
    </button>
  );
}

export function IconButton({ icon: Icon, label, className = '', ...props }) {
  return (
    <button className={`icon-btn ${className}`.trim()} aria-label={label} title={label} {...props}>
      <Icon size={16} aria-hidden="true" />
    </button>
  );
}

/* ------------------------------------------------------------------ */
/* Badges & statuts                                                    */
/* ------------------------------------------------------------------ */

const GOOD = ['approved', 'completed', 'success', 'resolved', 'published', 'active', 'ok'];
const BAD = ['rejected', 'failed', 'cancelled', 'hidden', 'suspended', 'breach', 'inactive'];
const WARN = ['pending', 'in_progress', 'accepted', 'reported', 'draft', 'unknown', 'warn'];
const INFO = ['open', 'info', 'queued', 'offered'];

export function statusTone(value) {
  if (GOOD.includes(value)) return 'good';
  if (BAD.includes(value)) return 'bad';
  if (WARN.includes(value)) return 'warn';
  if (INFO.includes(value)) return 'info';
  return 'neutral';
}

export function Badge({ value, tone, dot = true, pulse = false, children, className = '' }) {
  const resolved = tone ?? statusTone(value);
  const live = ['live', 'in_progress', 'pending', 'unknown'].includes(value);
  return (
    <span
      className={`badge ${resolved === 'neutral' ? '' : resolved} ${live || pulse ? 'live' : ''} ${className}`.trim()}
    >
      {dot ? <span className="dot" aria-hidden="true" /> : null}
      {children ?? labels[value] ?? value ?? '—'}
    </span>
  );
}

export function StatusBadge({ value }) {
  const text =
    value === true ? 'Actif' : value === false ? 'Désactivé' : labels[value] ?? value ?? '—';
  return <Badge value={value === true ? 'active' : value === false ? 'inactive' : value}>{text}</Badge>;
}

export function ScoreBadge({ value }) {
  const score = Number(value ?? 0);
  const tone = score >= 85 ? 'good' : score >= 60 ? 'warn' : 'bad';
  return (
    <Badge tone={tone} dot={false}>
      {score}/100
    </Badge>
  );
}

export function LiveBadge({ live }) {
  return live ? (
    <Badge tone="good" pulse>
      En ligne
    </Badge>
  ) : (
    <Badge tone="neutral" dot={false}>
      Hors ligne
    </Badge>
  );
}

export function Stars({ rating }) {
  return (
    <span className="stars" aria-label={`${rating} sur 5`}>
      {Array.from({ length: 5 }).map((_, index) => (
        <React.Fragment key={index}>
          <StarIcon filled={index < Number(rating ?? 0)} />
        </React.Fragment>
      ))}
    </span>
  );
}

function StarIcon({ filled }) {
  return (
    <svg width="11" height="11" viewBox="0 0 24 24" aria-hidden="true">
      <path
        d="M12 2.6l2.9 6 6.6.9-4.8 4.6 1.2 6.5L12 17.5 6.1 20.6l1.2-6.5L2.5 9.5l6.6-.9z"
        fill={filled ? 'currentColor' : 'none'}
        stroke="currentColor"
        strokeWidth="1.6"
      />
    </svg>
  );
}

/* ------------------------------------------------------------------ */
/* Surfaces                                                            */
/* ------------------------------------------------------------------ */

export function Card({ title, subtitle, icon: Icon, actions, footer, flush, className = '', children }) {
  return (
    <section className={`card ${className}`.trim()}>
      {title || actions ? (
        <header className="card-head">
          <div>
            <h2 className="card-title">
              {Icon ? <Icon size={15} aria-hidden="true" /> : null}
              {title}
            </h2>
            {subtitle ? <p className="card-sub">{subtitle}</p> : null}
          </div>
          {actions ? <div className="card-actions">{actions}</div> : null}
        </header>
      ) : null}
      <div className={`card-body ${flush ? 'flush' : ''}`.trim()}>{children}</div>
      {footer ? <footer className="card-foot">{footer}</footer> : null}
    </section>
  );
}

export function StatCard({ label, value, unit, meta, trend, icon: Icon, href, onNavigate, tone }) {
  const content = (
    <>
      <span className="stat-label">
        {label}
        {Icon ? <Icon size={14} aria-hidden="true" /> : null}
      </span>
      <p className="stat-value">
        {value}
        {unit ? <small> {unit}</small> : null}
      </p>
      <span className="stat-meta">
        {trend ? <span className={`trend ${trend.direction}`}>{trend.label}</span> : null}
        {meta ? <span>{meta}</span> : null}
      </span>
    </>
  );
  if (onNavigate) {
    return (
      <button
        type="button"
        className="stat"
        onClick={onNavigate}
        style={{ textAlign: 'left', cursor: 'pointer', color: 'inherit', font: 'inherit' }}
      >
        {content}
      </button>
    );
  }
  if (href) {
    return (
      <a className="stat" href={href} style={{ color: 'inherit' }}>
        {content}
      </a>
    );
  }
  return <div className={`stat ${tone ?? ''}`.trim()}>{content}</div>;
}

export function PageHead({ title, subtitle, breadcrumb, actions, meta }) {
  return (
    <header className="page-head">
      <div>
        {breadcrumb ? (
          <nav className="breadcrumb" aria-label="Fil d’Ariane">
            {breadcrumb}
          </nav>
        ) : null}
        <h1 className="page-title">
          {title}
          {meta}
        </h1>
        {subtitle ? <p className="page-sub">{subtitle}</p> : null}
      </div>
      {actions ? <div className="page-actions">{actions}</div> : null}
    </header>
  );
}

export function KeyValue({ rows }) {
  return (
    <dl className="kv">
      {rows
        .filter((row) => row && row.value !== undefined && row.value !== null && row.value !== '')
        .map((row) => (
          <div className="kv-row" key={row.label}>
            <dt className="kv-label">{row.label}</dt>
            <dd className={`kv-value ${row.mono ? 'mono' : ''}`.trim()}>{row.value}</dd>
          </div>
        ))}
    </dl>
  );
}

/* ------------------------------------------------------------------ */
/* États vides, chargement                                             */
/* ------------------------------------------------------------------ */

export function Empty({ title = 'Aucun résultat', message, icon: Icon = Inbox, action }) {
  return (
    <div className="empty">
      <span className="empty-icon">
        <Icon size={18} aria-hidden="true" />
      </span>
      <h3>{title}</h3>
      {message ? <p>{message}</p> : null}
      {action ? <div style={{ marginTop: 6 }}>{action}</div> : null}
    </div>
  );
}

export function Loading({ label = 'Chargement des données…' }) {
  return (
    <div role="status" aria-live="polite" className="loading">
      <span className="spinner" aria-hidden="true" />
      {label}
    </div>
  );
}

export function SkeletonRows({ rows = 6, columns = 5 }) {
  return (
    <div style={{ padding: '14px 18px' }} aria-hidden="true">
      {Array.from({ length: rows }).map((_, row) => (
        <div key={row} style={{ display: 'grid', gap: 12, gridTemplateColumns: `repeat(${columns}, 1fr)`, padding: '10px 0' }}>
          {Array.from({ length: columns }).map((__, column) => (
            <span
              key={column}
              className={`skeleton skeleton-line ${column === 0 ? 'w-80' : 'w-60'}`.trim()}
            />
          ))}
        </div>
      ))}
    </div>
  );
}

export function ErrorBanner({ message, onRetry }) {
  if (!message) return null;
  return (
    <div role="alert" className="error">
      <span className="inline">
        <CircleAlert size={14} aria-hidden="true" />
        {message}
      </span>
      {onRetry ? (
        <Button size="sm" variant="ghost" onClick={onRetry}>
          Réessayer
        </Button>
      ) : null}
    </div>
  );
}

/* ------------------------------------------------------------------ */
/* Formulaires                                                         */
/* ------------------------------------------------------------------ */

export function Field({ label, hint, error, htmlFor, children }) {
  return (
    <div className="field">
      {label ? (
        <label className="field-label" htmlFor={htmlFor}>
          {label}
        </label>
      ) : null}
      {children}
      {error ? <span className="field-error">{error}</span> : null}
      {!error && hint ? <span className="field-hint">{hint}</span> : null}
    </div>
  );
}

export function Select({ options = [], placeholder, ...props }) {
  return (
    <select className="select" {...props}>
      {placeholder ? <option value="">{placeholder}</option> : null}
      {options.map((option) => {
        const value = option.value ?? option;
        const label = option.label ?? labels[option] ?? option;
        return (
          <option key={value} value={value}>
            {label}
          </option>
        );
      })}
    </select>
  );
}

export function Segmented({ options, value, onChange, label }) {
  return (
    <div className="segmented" role="group" aria-label={label}>
      {options.map((option) => {
        const optionValue = option.value ?? option;
        const optionLabel = option.label ?? labels[option] ?? option;
        return (
          <button
            key={optionValue}
            type="button"
            aria-pressed={value === optionValue}
            className={value === optionValue ? 'active' : ''}
            onClick={() => onChange(optionValue)}
          >
            {optionLabel}
          </button>
        );
      })}
    </div>
  );
}

export function Tabs({ tabs, value, onChange }) {
  return (
    <div className="tabs" role="tablist">
      {tabs
        .filter((tab) => !tab.hidden)
        .map((tab) => (
          <button
            key={tab.value}
            role="tab"
            type="button"
            aria-selected={value === tab.value}
            className={`tab ${value === tab.value ? 'active' : ''}`.trim()}
            onClick={() => onChange(tab.value)}
          >
            {tab.label}
            {tab.count !== undefined ? <span className="count">{tab.count}</span> : null}
          </button>
        ))}
    </div>
  );
}

export function Checkbox({ label, ...props }) {
  return (
    <label className="checkbox">
      <input type="checkbox" {...props} />
      <span>{label}</span>
    </label>
  );
}

export function CopyButton({ value, label = 'Copier' }) {
  const [copied, setCopied] = useState(false);
  const [copyError, setCopyError] = useState(false);
  const resetTimer = useRef(null);

  useEffect(() => () => window.clearTimeout(resetTimer.current), []);

  return (
    <button
      type="button"
      className="btn btn-ghost btn-sm"
      onClick={async () => {
        window.clearTimeout(resetTimer.current);
        try {
          await navigator.clipboard.writeText(String(value ?? ''));
          setCopied(true);
          setCopyError(false);
          resetTimer.current = window.setTimeout(() => setCopied(false), 1600);
        } catch {
          setCopied(false);
          setCopyError(true);
          resetTimer.current = window.setTimeout(() => setCopyError(false), 2400);
        }
      }}
      aria-live="polite"
    >
      {copied ? <Check size={12} aria-hidden="true" /> : <Copy size={12} aria-hidden="true" />}
      {copyError ? 'Copie impossible' : copied ? 'Copié' : label}
    </button>
  );
}

/* ------------------------------------------------------------------ */
/* Pagination                                                          */
/* ------------------------------------------------------------------ */

export function Pagination({ page, pageSize, total, onPage }) {
  const pages = Math.max(1, Math.ceil((total ?? 0) / pageSize));
  const from = total ? page * pageSize + 1 : 0;
  const to = Math.min((page + 1) * pageSize, total ?? 0);
  return (
    <div className="pagination">
      <span>
        {from}–{to} sur {total ?? 0} résultat{(total ?? 0) > 1 ? 's' : ''}
      </span>
      <div className="pages">
        <Button size="sm" variant="secondary" disabled={page === 0} onClick={() => onPage(page - 1)}>
          <ChevronLeft size={13} aria-hidden="true" />
          Précédent
        </Button>
        <span className="mono" style={{ padding: '0 6px' }}>
          {page + 1} / {pages}
        </span>
        <Button
          size="sm"
          variant="secondary"
          disabled={(page + 1) * pageSize >= (total ?? 0)}
          onClick={() => onPage(page + 1)}
        >
          Suivant
          <ChevronRight size={13} aria-hidden="true" />
        </Button>
      </div>
    </div>
  );
}

/* ------------------------------------------------------------------ */
/* Modale accessible                                                   */
/* ------------------------------------------------------------------ */

export function Modal({ title, subtitle, onClose, children, footer, wide = false, labelledBy }) {
  const ref = useRef(null);
  const generatedId = useId();
  const titleId = labelledBy ?? generatedId;
  const closeRef = useRef(onClose);
  closeRef.current = onClose;

  useEffect(() => {
    const previous = document.activeElement;
    const node = ref.current;
    const focusable = node?.querySelector(
      'input, select, textarea, button:not([data-close]), [href]'
    );
    focusable?.focus?.();

    const onKeyDown = (event) => {
      if (event.key === 'Escape') {
        event.stopPropagation();
        closeRef.current?.();
        return;
      }
      if (event.key !== 'Tab' || !node) return;
      const elements = Array.from(
        node.querySelectorAll('input, select, textarea, button, [href], [tabindex]:not([tabindex="-1"])')
      ).filter((element) => !element.hasAttribute('disabled'));
      if (!elements.length) return;
      const first = elements[0];
      const last = elements[elements.length - 1];
      if (event.shiftKey && document.activeElement === first) {
        event.preventDefault();
        last.focus();
      } else if (!event.shiftKey && document.activeElement === last) {
        event.preventDefault();
        first.focus();
      }
    };

    document.addEventListener('keydown', onKeyDown);
    const previousOverflow = document.body.style.overflow;
    document.body.style.overflow = 'hidden';
    return () => {
      document.removeEventListener('keydown', onKeyDown);
      document.body.style.overflow = previousOverflow;
      previous?.focus?.();
    };
  }, []);

  return (
    <div className="modal-backdrop" role="presentation" onMouseDown={(e) => e.target === e.currentTarget && onClose?.()}>
      <section
        ref={ref}
        role="dialog"
        aria-modal="true"
        aria-labelledby={title ? titleId : undefined}
        className={`modal ${wide ? 'wide' : ''}`.trim()}
      >
        <header className="modal-head">
          <div>
            <h2 id={titleId}>{title}</h2>
            {subtitle ? <p>{subtitle}</p> : null}
          </div>
          <button type="button" className="icon-btn" data-close onClick={onClose} aria-label="Fermer">
            <X size={16} aria-hidden="true" />
          </button>
        </header>
        <div className="modal-body">{children}</div>
        {footer ? <footer className="modal-foot">{footer}</footer> : null}
      </section>
    </div>
  );
}

/* ------------------------------------------------------------------ */
/* Toasts                                                              */
/* ------------------------------------------------------------------ */

const ToastContext = createContext({ push: () => {} });

export function ToastProvider({ children }) {
  const [toasts, setToasts] = useState([]);
  const timers = useRef(new Map());

  useEffect(() => () => {
    timers.current.forEach((timer) => window.clearTimeout(timer));
    timers.current.clear();
  }, []);

  const push = useCallback((toast) => {
    const id = crypto.randomUUID();
    setToasts((current) => [...current.slice(-2), { id, ...toast }]);
    const timer = window.setTimeout(() => {
      timers.current.delete(id);
      setToasts((current) => current.filter((item) => item.id !== id));
    }, 6000);
    timers.current.set(id, timer);
  }, []);

  const dismiss = useCallback((id) => {
    window.clearTimeout(timers.current.get(id));
    timers.current.delete(id);
    setToasts((current) => current.filter((item) => item.id !== id));
  }, []);

  const value = useMemo(() => ({ push }), [push]);

  return (
    <ToastContext.Provider value={value}>
      {children}
      <div className="toast-stack" aria-live="polite" aria-atomic="false">
        {toasts.map((toast) => (
          <div key={toast.id} className={`toast ${toast.tone === 'bad' ? 'bad' : 'good'}`}>
            {toast.tone === 'bad' ? (
              <CircleAlert size={15} aria-hidden="true" />
            ) : (
              <CheckCircle2 size={15} aria-hidden="true" />
            )}
            <p>
              <strong>{toast.title}</strong>
              {toast.message}
            </p>
            <button type="button" onClick={() => dismiss(toast.id)} aria-label="Fermer la notification">
              <X size={13} aria-hidden="true" />
            </button>
          </div>
        ))}
      </div>
    </ToastContext.Provider>
  );
}

export function useToast() {
  return useContext(ToastContext);
}

/* ------------------------------------------------------------------ */
/* Cellules de tableau                                                 */
/* ------------------------------------------------------------------ */

export function cell(value, column = {}, row = {}, role) {
  if (column.key === 'currency' || column.key === 'active_currency') {
    return row[column.key] === 'CDF' ? 'CDF' : 'À rapprocher';
  }
  const masked = column.mask && masksPii(role);
  let display = value;

  if (masked && value != null) {
    if (column.mask === 'name') display = maskName(value);
    if (column.mask === 'phone') display = maskPhone(value);
    if (column.mask === 'coord') display = maskCoord(value);
  }

  switch (column.format) {
    case 'money':
      return <span className="tnum">{money(display, row.currency)}</span>;
    case 'percent':
      return <span className="tnum">{percent(display)}</span>;
    case 'date':
      return <span className="tnum">{date(display)}</span>;
    case 'dateOnly':
      return <span className="tnum">{dateOnly(display)}</span>;
    case 'time':
      return <span className="tnum">{timeOnly(display)}</span>;
    case 'relative':
      return (
        <span className="tnum" title={date(display)}>
          {relativeTime(display)}
        </span>
      );
    case 'status':
      return <StatusBadge value={display} />;
    case 'role':
      return (
        <Badge tone={display === 'super_admin' ? 'gold' : 'neutral'} dot={false}>
          {labels[display] ?? display}
        </Badge>
      );
    case 'suspended':
      return display ? (
        <Badge tone="bad">Suspendu</Badge>
      ) : (
        <Badge tone="good">Actif</Badge>
      );
    case 'active':
      return display ? <Badge tone="good">Actif</Badge> : <Badge tone="bad">Désactivé</Badge>;
    case 'live':
      return <LiveBadge live={Boolean(display)} />;
    case 'boolean':
      return display ? 'Oui' : 'Non';
    case 'score':
      return <ScoreBadge value={display} />;
    case 'rating':
      return (
        <span className="inline">
          <Stars rating={display} />
          <span className="tnum muted">{display ?? '—'}</span>
        </span>
      );
    case 'reference':
      return display ? <span className="mono">{String(display).slice(0, 18)}</span> : <span className="cell-empty">—</span>;
    case 'actor':
      return display ? <span className="mono">{String(display).slice(0, 8)}…</span> : <span className="cell-empty">Système</span>;
    case 'assignee':
      return display ? (
        <span className="mono">{String(display).slice(0, 8)}…</span>
      ) : (
        <span className="cell-empty">Non assigné</span>
      );
    case 'action':
      return <span>{actionLabels[display] ?? display ?? '—'}</span>;
    case 'phone':
      return <span className="tnum">{masked ? display : formatPhone(display)}</span>;
    case 'truncate':
      display = typeof display === 'string' ? sanitizeCurrencyHistory(display) : display;
      return (
        <span className="truncate" title={String(display ?? '')} style={{ maxWidth: 240 }}>
          {display || '—'}
        </span>
      );
    case 'text':
      display = typeof display === 'string' ? sanitizeCurrencyHistory(display) : display;
      return display || <span className="cell-empty">—</span>;
    default:
      if (display === null || display === undefined || display === '') {
        return <span className="cell-empty">—</span>;
      }
      if (typeof display === 'boolean') return display ? 'Oui' : 'Non';
      if (typeof display === 'string') display = sanitizeCurrencyHistory(display);
      return labels[display] ?? display;
  }
}

/* ------------------------------------------------------------------ */
/* Export CSV                                                          */
/* ------------------------------------------------------------------ */

export function ExportButton({ onClick, loading, label = 'Exporter CSV', disabled }) {
  return (
    <Button onClick={onClick} loading={loading} disabled={disabled} icon={undefined}>
      {loading ? 'Export en cours…' : label}
    </Button>
  );
}
