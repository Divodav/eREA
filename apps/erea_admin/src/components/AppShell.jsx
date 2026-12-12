import React, { useEffect, useMemo, useRef, useState } from 'react';
import { NavLink, useLocation, useNavigate } from 'react-router-dom';
import {
  ArrowLeftRight,
  AlertTriangle,
  ChevronRight,
  ClipboardList,
  History,
  LayoutDashboard,
  ListChecks,
  LogOut,
  MapPin,
  Menu,
  MessageSquare,
  RefreshCw,
  Scissors,
  Search,
  Settings,
  Shield,
  ShieldCheck,
  Smartphone,
  Star,
  Users,
  Wallet,
  X,
} from 'lucide-react';
import { db } from '../backend.js';
import { ROLE_SHORT, navigationFor } from '../capabilities.js';
import { IconButton, useToast } from './ui.jsx';

const ICONS = {
  LayoutDashboard,
  ListChecks,
  MapPin,
  Users,
  Scissors,
  ShieldCheck,
  ClipboardList,
  MessageSquare,
  Star,
  Wallet,
  ArrowLeftRight,
  Smartphone,
  AlertTriangle,
  Settings,
  Shield,
  History,
  Search,
};

export function AppShell({ role, session, children }) {
  const [menuOpen, setMenuOpen] = useState(false);
  const [paletteOpen, setPaletteOpen] = useState(false);
  const [topQuery, setTopQuery] = useState('');
  const [paletteQuery, setPaletteQuery] = useState('');
  const [activeIndex, setActiveIndex] = useState(0);
  const [now, setNow] = useState(() => new Date());
  const navigate = useNavigate();
  const location = useLocation();
  const { push } = useToast();
  const inputRef = useRef(null);

  const groups = useMemo(() => navigationFor(role), [role]);
  const flatItems = useMemo(() => groups.flatMap((group) => group.items), [groups]);
  const email = session?.user?.email ?? 'Opérateur';
  const initials = (email.split('@')[0] || 'ER').slice(0, 2).toUpperCase();

  useEffect(() => {
    setMenuOpen(false);
    setPaletteOpen(false);
  }, [location.pathname]);

  useEffect(() => {
    const timer = window.setInterval(() => setNow(new Date()), 60000);
    return () => window.clearInterval(timer);
  }, []);

  useEffect(() => {
    const onKeyDown = (event) => {
      if ((event.metaKey || event.ctrlKey) && event.key.toLowerCase() === 'k') {
        event.preventDefault();
        setPaletteOpen((open) => !open);
      }
      if (event.key === 'Escape') setPaletteOpen(false);
    };
    document.addEventListener('keydown', onKeyDown);
    return () => document.removeEventListener('keydown', onKeyDown);
  }, []);

  useEffect(() => {
    let timer;
    if (paletteOpen) {
      setPaletteQuery('');
      setActiveIndex(0);
      timer = window.setTimeout(() => inputRef.current?.focus(), 30);
    }
    return () => window.clearTimeout(timer);
  }, [paletteOpen]);

  const paletteActions = useMemo(() => {
    const term = paletteQuery.trim().toLowerCase();
    const navItems = flatItems.map((item) => ({
      id: item.to,
      label: item.label,
      group: 'Navigation',
      icon: ICONS[item.icon] ?? LayoutDashboard,
      run: () => navigate(item.to),
    }));
    const actions = [
      {
        id: 'refresh',
        label: 'Rafraîchir les données affichées',
        group: 'Actions',
        icon: RefreshCw,
        run: () => {
          window.dispatchEvent(new Event('erea:refresh'));
          push({ title: 'Actualisation demandée', message: 'Les vues visibles se rechargent.' });
        },
      },
      {
        id: 'queues',
        label: 'Ouvrir les files prioritaires',
        group: 'Actions',
        icon: ListChecks,
        run: () => navigate('/queues'),
      },
    ];
    const all = [...navItems, ...actions].filter((item) =>
      term ? item.label.toLowerCase().includes(term) : true
    );
    if (term) {
      all.push({
        id: 'search',
        label: `Rechercher « ${paletteQuery.trim()} » dans les dossiers`,
        group: 'Recherche',
        icon: Search,
        run: () => navigate(`/search?q=${encodeURIComponent(paletteQuery.trim())}`),
      });
    }
    return all;
  }, [flatItems, navigate, paletteQuery, push]);

  const onPaletteKeyDown = (event) => {
    if (event.key === 'ArrowDown') {
      event.preventDefault();
      setActiveIndex((index) => Math.min(index + 1, paletteActions.length - 1));
    }
    if (event.key === 'ArrowUp') {
      event.preventDefault();
      setActiveIndex((index) => Math.max(index - 1, 0));
    }
    if (event.key === 'Enter') {
      event.preventDefault();
      const action = paletteActions[activeIndex];
      if (action) {
        setPaletteOpen(false);
        action.run();
      }
    }
  };

  function submitSearch(event) {
    event.preventDefault();
    const term = topQuery.trim();
    if (!term) return;
    navigate(`/search?q=${encodeURIComponent(term)}`);
  }

  return (
    <div className="shell">
      {menuOpen ? (
        <button
          type="button"
          className="scrim"
          aria-label="Fermer le menu"
          onClick={() => setMenuOpen(false)}
        />
      ) : null}

      <aside className={`sidebar ${menuOpen ? 'open' : ''}`.trim()} aria-label="Navigation principale">
        <div className="sidebar-head">
          <NavLink to="/" className="brand" aria-label="eREA Admin — Tableau de bord">
            <img src="/logo_dark.png" alt="eREA" />
            <span className="brand-badge">ADMIN</span>
          </NavLink>
        </div>

        <div className="side-scroll">
          {groups.map((group) => (
            <div className="side-group" key={group.group}>
              <p className="side-group-title">{group.group}</p>
              {group.items.map((item) => {
                const Icon = ICONS[item.icon] ?? LayoutDashboard;
                return (
                  <NavLink
                    key={item.to}
                    to={item.to}
                    end={item.to === '/'}
                    className={({ isActive }) => `side-link ${isActive ? 'active' : ''}`}
                  >
                    <Icon size={16} aria-hidden="true" />
                    <span>{item.label}</span>
                  </NavLink>
                );
              })}
            </div>
          ))}
        </div>

        <div className="side-foot">
          <span className="env-pill">
            <span className="dot" aria-hidden="true" />
            {import.meta.env.VITE_APP_ENV === 'production' ? 'PROD · Kinshasa' : 'Environnement local'}
          </span>
          <small>Console eREA · sessions AAL2 uniquement</small>
        </div>
      </aside>

      <div className="main">
        <header className="topbar">
          <div className="topbar-left">
            <IconButton
              className="mobile-menu"
              icon={Menu}
              label="Ouvrir le menu"
              onClick={() => setMenuOpen(true)}
            />
            <form className="global-search" onSubmit={submitSearch} role="search">
              <Search size={15} aria-hidden="true" />
              <input
                aria-label="Recherche globale"
                placeholder="Rechercher un dossier, un téléphone, une référence…"
                value={topQuery}
                onChange={(event) => setTopQuery(event.target.value)}
              />
              <button
                type="button"
                className="kbd"
                onClick={() => setPaletteOpen(true)}
                aria-label="Ouvrir la palette de commandes"
                style={{ background: 'transparent', border: '1px solid var(--line)' }}
              >
                ⌘K
              </button>
            </form>
          </div>

          <div className="topbar-right">
            <span className="sync-state" title="Heure de Kinshasa">
              <span className="dot" aria-hidden="true" />
              <span>
                {now.toLocaleTimeString('fr-FR', {
                  hour: '2-digit',
                  minute: '2-digit',
                  timeZone: 'Africa/Kinshasa',
                })}{' '}
                · Kinshasa
              </span>
            </span>
            <span className="badge gold" title="Niveau d’assurance de la session">
              <ShieldCheck size={12} aria-hidden="true" />
              AAL2
            </span>
            <div className="operator">
              <div className="operator-meta">
                <span className="operator-name" title={email}>
                  {email}
                </span>
                <span className="operator-role">{ROLE_SHORT[role] ?? role}</span>
              </div>
              <span className="avatar gold" aria-hidden="true">
                {initials}
              </span>
              <IconButton icon={LogOut} label="Se déconnecter" onClick={() => db.auth.signOut()} />
            </div>
          </div>
        </header>

        <main className="content">{children}</main>
      </div>

      {paletteOpen ? (
        <div
          className="modal-backdrop"
          role="presentation"
          onMouseDown={(event) => event.target === event.currentTarget && setPaletteOpen(false)}
        >
          <div className="palette" role="dialog" aria-modal="true" aria-label="Recherche et navigation">
            <div className="palette-input">
              <Search size={16} aria-hidden="true" />
              <input
                ref={inputRef}
                value={paletteQuery}
                placeholder="Nom, téléphone, référence, dossier…"
                aria-label="Rechercher"
                onChange={(event) => {
                  setPaletteQuery(event.target.value);
                  setActiveIndex(0);
                }}
                onKeyDown={onPaletteKeyDown}
              />
              <button
                type="button"
                className="icon-btn"
                onClick={() => setPaletteOpen(false)}
                aria-label="Fermer"
              >
                <X size={15} />
              </button>
            </div>
            <div className="palette-list">
              {paletteActions.length === 0 ? (
                <p className="empty p" style={{ padding: 20 }}>
                  Aucune action ne correspond à cette recherche.
                </p>
              ) : null}
              {paletteActions.map((action, index) => {
                const Icon = action.icon;
                const isNewGroup =
                  index === 0 || paletteActions[index - 1].group !== action.group;
                return (
                  <React.Fragment key={action.id}>
                    {isNewGroup ? <p className="palette-group">{action.group}</p> : null}
                    <button
                      type="button"
                      className={`palette-item ${activeIndex === index ? 'active' : ''}`.trim()}
                      onMouseEnter={() => setActiveIndex(index)}
                      onClick={() => {
                        setPaletteOpen(false);
                        action.run();
                      }}
                    >
                      <Icon size={14} aria-hidden="true" />
                      {action.label}
                      <ChevronRight size={12} aria-hidden="true" style={{ marginLeft: 'auto' }} />
                    </button>
                  </React.Fragment>
                );
              })}
            </div>
            <div className="card-foot">
              <span>↑ ↓ pour naviguer · Entrée pour ouvrir · Échap pour fermer</span>
              <span>{flatItems.length} rubriques autorisées</span>
            </div>
          </div>
        </div>
      ) : null}
    </div>
  );
}
