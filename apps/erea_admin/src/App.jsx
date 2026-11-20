import React from 'react';
import { NavLink, Route, Routes } from 'react-router-dom';
import { ShieldAlert } from 'lucide-react';
import { AuthProvider, Logo, Login, Mfa, Recovery, useAuth } from './auth.jsx';
import { db } from './backend.js';
import { canRead } from './capabilities.js';
import { AppShell } from './components/AppShell.jsx';
import { Button, Empty, ErrorBanner, Loading } from './components/ui.jsx';
import {
  Audit,
  Dashboard,
  DataPage,
  DetailPage,
  Finance,
  Live,
  Queues,
  Search,
  Settings,
} from './pages/index.js';
import { catalog } from './catalog.js';

export default function App() {
  return (
    <AuthProvider>
      <AdminErrorBoundary>
        <Gate />
      </AdminErrorBoundary>
    </AuthProvider>
  );
}

class AdminErrorBoundary extends React.Component {
  state = { hasError: false };

  static getDerivedStateFromError() {
    return { hasError: true };
  }

  render() {
    if (!this.state.hasError) return this.props.children;
    return (
      <main className="auth">
        <section className="auth-card" role="alert">
          <Logo />
          <h1>La page n’a pas pu s’afficher</h1>
          <p className="auth-sub">
            Vos données n’ont pas été modifiées. Rechargez la console; si le problème
            revient, transmettez l’heure et la rubrique concernée au support.
          </p>
          <Button variant="primary" size="lg" block onClick={() => window.location.reload()}>
            Recharger la console
          </Button>
        </section>
      </main>
    );
  }
}

function Gate() {
  const { session, role, membership, ready, error, recovering } = useAuth();

  if (!ready)
    return (
      <main className="auth">
        <Loading label="Initialisation de la session sécurisée…" />
      </main>
    );
  if (recovering) return <Recovery />;
  if (!session) return <Login />;
  if (role) return <Shell role={role} session={session} />;
  if (membership === null)
    return (
      <main className="auth">
        <Loading label="Vérification de vos droits…" />
      </main>
    );

  if (membership === false || !membership.is_active) {
    return (
      <main className="auth">
        <section className="auth-card">
          <Logo />
          <h1>Accès refusé</h1>
          <p className="auth-sub">
            Votre compte ne dispose pas d’une adhésion administrateur active. Contactez un
            super administrateur pour obtenir un rôle nominatif.
          </p>
          <ErrorBanner message={error} />
          <Button variant="secondary" block onClick={() => db.auth.signOut()}>
            Se déconnecter
          </Button>
          <div className="auth-note" style={{ marginTop: 14 }}>
            <ShieldAlert size={13} aria-hidden="true" />
            <span>
              Les comptes partagés sont interdits. Chaque opérateur doit disposer de son
              propre accès et de son propre second facteur.
            </span>
          </div>
        </section>
      </main>
    );
  }

  return <Mfa />;
}

function Access({ section, children }) {
  const { role } = useAuth();
  if (!canRead(role, section)) {
    return (
      <>
        <h1 className="page-title" style={{ marginBottom: 12 }}>
          Accès refusé
        </h1>
        <Empty
          title="Rubrique non autorisée"
          message="Votre rôle ne permet pas de consulter cette rubrique. La restriction est également appliquée côté serveur par les politiques RLS."
          action={
            <NavLink to="/" className="btn btn-secondary">
              Retour au tableau de bord
            </NavLink>
          }
        />
      </>
    );
  }
  return children;
}

function Shell({ role, session }) {
  const detailRoutes = [...new Set(Object.values(catalog).map((config) => config.detail).filter(Boolean))];

  return (
    <AppShell role={role} session={session}>
      <Routes>
        <Route path="/" element={<Dashboard />} />
        <Route
          path="/queues"
          element={
            <Access section="queues">
              <Queues />
            </Access>
          }
        />
        <Route
          path="/live"
          element={
            <Access section="live">
              <Live />
            </Access>
          }
        />
        <Route
          path="/search"
          element={
            <Access section="search">
              <Search />
            </Access>
          }
        />
        <Route
          path="/finance"
          element={
            <Access section="finance">
              <Finance />
            </Access>
          }
        />
        <Route path="/settings" element={<Settings />} />
        <Route
          path="/audit"
          element={
            <Access section="audit">
              <Audit />
            </Access>
          }
        />

        {Object.keys(catalog)
          .filter((kind) => kind !== 'audit')
          .map((kind) => (
          <Route
            key={kind}
            path={`/${kind}`}
            element={
              <Access section={kind}>
                <DataPage key={kind} kind={kind} />
              </Access>
            }
          />
        ))}

        {detailRoutes.map((kind) => (
          <Route
            key={`detail-${kind}`}
            path={`/${kind}/:id`}
            element={
              <Access section={kind}>
                <DetailPage kind={kind} />
              </Access>
            }
          />
        ))}

        <Route
          path="*"
          element={
            <Empty
              title="Page introuvable"
              message="Cette adresse ne correspond à aucune rubrique de la console."
              action={
                <NavLink to="/" className="btn btn-secondary">
                  Retour au tableau de bord
                </NavLink>
              }
            />
          }
        />
      </Routes>
    </AppShell>
  );
}
