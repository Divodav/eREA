import React, { useCallback, useEffect, useRef, useState } from 'react';
import {
  Check,
  CheckCircle2,
  Clock3,
  ExternalLink,
  LockKeyhole,
  LogOut,
  Minus,
  Plus,
  RefreshCw,
  ShieldCheck,
  Smartphone,
  X,
  XCircle,
} from 'lucide-react';
import { Link } from 'react-router-dom';
import {
  MINIMUM_CDF,
  MINIMUM_RECHARGE_CDF,
  formatCdf,
  normalizedPhone,
  parseAmount,
  rechargeAmountError,
} from '../lib/recharge.js';
import { RECHARGE_NOT_SENT, SESSION_EXPIRED, activeSession, isUnauthorized } from '../lib/session.js';
import { supabase } from '../lib/supabase.js';

const OPERATORS = [
  { id: 'mpesa', name: 'M-Pesa', network: 'Vodacom RDC', color: '#e60000' },
  { id: 'orange', name: 'Orange Money', network: 'Orange RDC', color: '#ff7900' },
  { id: 'airtel', name: 'Airtel Money', network: 'Airtel RDC', color: '#e40000' },
  { id: 'afrimoney', name: 'Afrimoney', network: 'Africell RDC', color: '#7b2cbf' },
];

const AMOUNTS = [15000, 25000, 50000, 100000];
const ACTIVE_STATUSES = new Set(['pending', 'unknown']);

// Aperçu local uniquement (`npm run dev` puis /espace-pro?demo) : affiche
// l'espace connecté avec des données fictives, sans aucun appel réseau.
// `import.meta.env.DEV` vaut false en build : ce code est retiré en production.
const DEMO = import.meta.env.DEV
  && typeof window !== 'undefined'
  && new URLSearchParams(window.location.search).has('demo');

const DEMO_PROFILE = { id: 'demo', role: 'pro', full_name: 'Grâce Mbuyi', phone_number: '+243 812 345 678' };
const DEMO_REQUESTS = [
  { id: 'd1', amount: 25000, currency: 'CDF', phone: '243812345678', operator: 'mpesa', reference: 'EREA-RC-7Q4K2M', status: 'pending', created_at: new Date(Date.now() - 6 * 60000).toISOString() },
  { id: 'd2', amount: 15000, currency: 'CDF', phone: '243812345678', operator: 'orange', reference: 'EREA-RC-5H8T1B', status: 'success', created_at: new Date(Date.now() - 3 * 86400000).toISOString() },
  { id: 'd3', amount: 50000, currency: 'CDF', phone: '243812345678', operator: 'airtel', reference: 'EREA-RC-2N6W9X', status: 'failed', created_at: new Date(Date.now() - 9 * 86400000).toISOString() },
];


function formatDate(value) {
  if (!value) return '—';
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return '—';
  return new Intl.DateTimeFormat('fr-CD', {
    dateStyle: 'medium',
    timeStyle: 'short',
    timeZone: 'Africa/Kinshasa',
  }).format(date);
}


function statusFor(request) {
  switch (request?.status) {
    case 'success':
      return { label: 'Confirmée', className: 'bg-emerald-50 text-emerald-800 ring-emerald-600/15', dot: 'bg-emerald-500', icon: CheckCircle2 };
    case 'failed':
      return { label: 'Échouée', className: 'bg-red-50 text-red-800 ring-red-600/15', dot: 'bg-red-500', icon: XCircle };
    case 'unknown':
      return { label: 'Vérification', className: 'bg-amber-50 text-amber-900 ring-amber-600/20', dot: 'bg-amber-500', icon: RefreshCw };
    default:
      return { label: 'En attente', className: 'bg-sky-50 text-sky-800 ring-sky-600/15', dot: 'bg-sky-500', icon: Clock3 };
  }
}

export default function ProPortalPage() {
  const [session, setSession] = useState(null);
  const [authLoading, setAuthLoading] = useState(true);
  const [authorizing, setAuthorizing] = useState(false);
  const [profile, setProfile] = useState(null);
  const [balance, setBalance] = useState(0);
  const [walletEligible, setWalletEligible] = useState(false);
  const [requests, setRequests] = useState([]);
  const [hasMoreRequests, setHasMoreRequests] = useState(false);
  const [loadingMoreRequests, setLoadingMoreRequests] = useState(false);
  const [amount, setAmount] = useState('');
  const [phone, setPhone] = useState('');
  const [operator, setOperator] = useState('mpesa');
  const [working, setWorking] = useState(false);
  const [checkingRequests, setCheckingRequests] = useState(() => new Set());
  const [error, setError] = useState('');
  const [notice, setNotice] = useState('');
  const [sheetOpen, setSheetOpen] = useState(false);
  const [tracked, setTracked] = useState(null);
  const [filter, setFilter] = useState('all');
  const requestKey = useRef(null);
  const checkingRequestIds = useRef(new Set());
  const requestsRef = useRef(requests);
  requestsRef.current = requests;
  const sessionRef = useRef(session);
  sessionRef.current = session;
  const restoring = useRef(null);

  const refreshOwnData = useCallback(async (userId, { append = false } = {}) => {
    if (DEMO || !supabase || !userId) return;
    const start = append ? requestsRef.current.length : 0;
    const pageSize = append ? 50 : Math.max(50, requestsRef.current.length);
    const [walletResult, rechargeResult] = await Promise.all([
      supabase
        .from('wallet_accounts')
        .select('balance,currency,updated_at')
        .eq('pro_id', userId)
        .eq('currency', 'CDF')
        .maybeSingle(),
      supabase
        .from('recharge_requests')
        .select('id,amount,currency,phone,operator,reference,status,message,created_at,updated_at', { count: 'exact' })
        .eq('pro_id', userId)
        .order('created_at', { ascending: false })
        .range(start, start + pageSize - 1),
    ]);
    if (walletResult.error) throw walletResult.error;
    if (rechargeResult.error) throw rechargeResult.error;
    const currentBalance = Number(walletResult.data?.balance ?? 0);
    setBalance(currentBalance);
    setWalletEligible(currentBalance >= MINIMUM_CDF);
    const nextRequests = rechargeResult.data ?? [];
    setRequests((current) => append ? [...current, ...nextRequests] : nextRequests);
    setHasMoreRequests((rechargeResult.count ?? (start + nextRequests.length)) > start + nextRequests.length);
  }, []);

  // Un seul rétablissement à la fois, partagé par les vérifications en cours.
  const ensureSession = useCallback(() => {
    restoring.current ??= activeSession(supabase.auth, sessionRef.current)
      .finally(() => { restoring.current = null; });
    return restoring.current;
  }, []);

  const expireSession = useCallback((message) => {
    setSheetOpen(false);
    setTracked(null);
    setNotice('');
    setSession(null);
    setProfile(null);
    setError(message);
    void supabase.auth.signOut({ scope: 'local' }).catch(() => {});
  }, []);

  const authorizeSession = useCallback(async (nextSession) => {
    if (!supabase || !nextSession?.user?.id) {
      setAuthorizing(false);
      setProfile(null);
      return;
    }
    setAuthorizing(true);
    setError('');
    try {
      const { data, error: profileError } = await supabase
        .from('profiles')
        .select('id,role,full_name,phone_number')
        .eq('id', nextSession.user.id)
        .maybeSingle();
      if (profileError) throw profileError;
      if (data?.role !== 'pro') {
        setProfile(null);
        setError('Cet accès est réservé aux comptes professionnels eREA.');
        await supabase.auth.signOut();
        return;
      }
      setProfile(data);
      setPhone((current) => current || data.phone_number || '');
      await refreshOwnData(data.id);
    } catch {
      setProfile(null);
      setError('Impossible de charger votre espace. Vérifiez votre connexion puis réessayez.');
    } finally {
      setAuthorizing(false);
      setAuthLoading(false);
    }
  }, [refreshOwnData]);

  useEffect(() => {
    document.title = 'Espace Pro sécurisé — eREA';
    const robots = document.querySelector('meta[name="robots"]');
    const previousRobots = robots?.getAttribute('content');
    let addedRobots = null;
    if (!robots) {
      addedRobots = document.createElement('meta');
      addedRobots.name = 'robots';
      document.head.appendChild(addedRobots);
    }
    (robots ?? addedRobots).setAttribute('content', 'noindex,nofollow');

    if (DEMO) {
      setSession({ user: { id: DEMO_PROFILE.id } });
      setProfile(DEMO_PROFILE);
      setPhone(DEMO_PROFILE.phone_number);
      const demoBalance = Number(new URLSearchParams(window.location.search).get('demo') || -27201);
      setBalance(demoBalance);
      setWalletEligible(demoBalance >= MINIMUM_CDF);
      setRequests(DEMO_REQUESTS);
      setAuthLoading(false);
      return () => {
        document.title = 'eREA — Coiffure, manucure et maquillage à Kinshasa';
        if (robots && previousRobots !== null) robots.setAttribute('content', previousRobots);
        if (addedRobots) addedRobots.remove();
      };
    }

    if (!supabase) {
      setAuthLoading(false);
      setError('L’espace sécurisé est momentanément indisponible.');
      return () => {
        document.title = 'eREA — Coiffure, manucure et maquillage à Kinshasa';
        if (robots && previousRobots !== null) robots.setAttribute('content', previousRobots);
        if (addedRobots) addedRobots.remove();
      };
    }

    let mounted = true;
    const { data: { subscription } } = supabase.auth.onAuthStateChange((_event, nextSession) => {
      if (!mounted) return;
      setSession(nextSession);
      // Session rétablie en pleine recharge : le compte est déjà chargé.
      if (nextSession && restoring.current) return;
      if (nextSession) {
        setAuthLoading(true);
        window.setTimeout(() => {
          if (mounted) void authorizeSession(nextSession);
        }, 0);
      } else {
        setProfile(null);
        setRequests([]);
        setHasMoreRequests(false);
        setBalance(0);
        setWalletEligible(false);
        setAuthorizing(false);
        setAuthLoading(false);
      }
    });

    const fragment = new URLSearchParams(window.location.hash.replace(/^#/, ''));
    const handoffCode = fragment.get('pro_handoff');
    if (handoffCode) {
      // Le code est à usage unique et reste dans le fragment, jamais dans les
      // journaux HTTP. On le retire de l'historique avant tout appel réseau.
      window.history.replaceState(null, '', `${window.location.pathname}${window.location.search}`);
      void (async () => {
        try {
          const { data, error: handoffError } = await supabase.functions.invoke(
            'redeem-pro-portal-handoff',
            { body: { code: handoffCode } },
          );
          if (handoffError) throw handoffError;
          const { data: sessionData, error: sessionError } = await supabase.auth.setSession({
            access_token: data?.access_token,
            refresh_token: data?.refresh_token,
          });
          if (sessionError || !sessionData.session) throw sessionError ?? new Error('Session indisponible');
          if (!mounted) return;
          setSession(sessionData.session);
          await authorizeSession(sessionData.session);
        } catch {
          if (!mounted) return;
          setError('Le transfert sécurisé a expiré. Retournez dans eREA Pro et réessayez.');
          setAuthLoading(false);
        }
      })();
    } else {
      void supabase.auth.getSession().then(({ data, error: sessionError }) => {
        if (!mounted) return;
        if (sessionError) {
          setAuthLoading(false);
          setError('Impossible de vérifier votre session. Rechargez cette page.');
          return;
        }
        setSession(data.session);
        if (data.session) void authorizeSession(data.session);
        else setAuthLoading(false);
      });
    }

    return () => {
      mounted = false;
      subscription.unsubscribe();
      document.title = 'eREA — Coiffure, manucure et maquillage à Kinshasa';
      if (robots && previousRobots !== null) robots.setAttribute('content', previousRobots);
      if (addedRobots) addedRobots.remove();
    };
  }, [authorizeSession]);

  useEffect(() => {
    if (!profile?.id || !supabase) return undefined;
    let refreshQueued = false;
    const refresh = () => {
      if (refreshQueued) return;
      refreshQueued = true;
      window.setTimeout(() => {
        refreshQueued = false;
        void refreshOwnData(profile.id).catch(() => {});
      }, 120);
    };
    const channel = supabase
      .channel(`pro-wallet:${profile.id}`)
      .on('postgres_changes', {
        event: '*', schema: 'public', table: 'wallet_accounts',
        filter: `pro_id=eq.${profile.id}`,
      }, refresh)
      .on('postgres_changes', {
        event: '*', schema: 'public', table: 'recharge_requests',
        filter: `pro_id=eq.${profile.id}`,
      }, refresh)
      .subscribe();
    return () => { void supabase.removeChannel(channel); };
  }, [profile?.id, refreshOwnData]);

  const checkRequest = useCallback(async (requestId, silent = false) => {
    if (DEMO && requestId) {
      // Aperçu local : la vérification confirme le paiement simulé.
      const target = requestsRef.current.find((item) => item.id === requestId);
      if (target && ACTIVE_STATUSES.has(target.status) && !silent) {
        setRequests((current) => current.map((item) => (item.id === requestId ? { ...item, status: 'success' } : item)));
        setBalance((current) => {
          const next = current + Number(target.amount);
          setWalletEligible(next >= MINIMUM_CDF);
          return next;
        });
      }
      return;
    }
    if (!supabase || !requestId || checkingRequestIds.current.has(requestId)) return;
    checkingRequestIds.current.add(requestId);
    setCheckingRequests(new Set(checkingRequestIds.current));
    if (!silent) {
      setError('');
      setNotice('Vérification du paiement en cours…');
    }
    try {
      const active = await ensureSession();
      if (!active) { expireSession(SESSION_EXPIRED); return; }
      const { error: reconcileError } = await supabase.functions.invoke('reconcile-recharge', {
        body: { id: requestId },
        headers: { Authorization: `Bearer ${active.access_token}` },
      });
      if (reconcileError) throw reconcileError;
      if (active.user?.id) await refreshOwnData(active.user.id);
      if (!silent) setNotice('Statut actualisé.');
    } catch (failure) {
      if (isUnauthorized(failure)) { expireSession(SESSION_EXPIRED); return; }
      if (!silent) setError('Le statut n’a pas pu être actualisé. Vous pouvez réessayer sans relancer le paiement.');
    } finally {
      checkingRequestIds.current.delete(requestId);
      setCheckingRequests(new Set(checkingRequestIds.current));
    }
  }, [refreshOwnData, ensureSession, expireSession]);

  useEffect(() => {
    if (!profile?.id) return undefined;
    const timer = window.setInterval(() => {
      const pending = requestsRef.current.filter((request) => ACTIVE_STATUSES.has(request.status));
      for (const request of pending) void checkRequest(request.id, true);
    }, 20000);
    return () => window.clearInterval(timer);
  }, [profile?.id, checkRequest]);

  async function signIn() {
    if (!supabase) return;
    setError('');
    const { error: signInError } = await supabase.auth.signInWithOAuth({
      provider: 'google',
      options: {
        redirectTo: `${window.location.origin}/espace-pro`,
        queryParams: { prompt: 'select_account' },
      },
    });
    if (signInError) setError('La connexion Google n’a pas pu démarrer. Réessayez.');
  }

  async function signOut() {
    if (DEMO) { window.location.assign('/'); return; }
    if (!supabase) return;
    await supabase.auth.signOut();
  }

  async function loadMoreRequests() {
    if (!profile || loadingMoreRequests || !hasMoreRequests) return;
    setLoadingMoreRequests(true);
    try {
      await refreshOwnData(profile.id, { append: true });
    } catch {
      setError('Impossible de charger la suite de l’historique. Réessayez.');
    } finally {
      setLoadingMoreRequests(false);
    }
  }

  async function startRecharge(event) {
    event.preventDefault();
    if ((!supabase && !DEMO) || !profile || working) return;
    setError('');
    setNotice('');
    const amountValue = parseAmount(amount);
    const amountError = rechargeAmountError(amountValue);
    if (amountError) {
      setError(amountError);
      return;
    }
    let mobile;
    try {
      mobile = normalizedPhone(phone);
    } catch (validationError) {
      setError(validationError.message);
      return;
    }
    const selectedOperator = OPERATORS.find((item) => item.id === operator);
    if (!selectedOperator) {
      setError('Choisissez un opérateur Mobile Money.');
      return;
    }
    const fingerprint = `${amountValue}:${operator}:${mobile}`;
    if (!requestKey.current || requestKey.current.fingerprint !== fingerprint) {
      requestKey.current = { fingerprint, key: window.crypto.randomUUID() };
    }
    const idempotencyKey = requestKey.current.key;

    if (DEMO) {
      const fake = {
        id: `demo-${Date.now()}`, amount: amountValue, currency: 'CDF', phone: mobile, operator,
        reference: `EREA-RC-${Math.random().toString(36).slice(2, 8).toUpperCase()}`,
        status: 'pending', created_at: new Date().toISOString(),
      };
      requestKey.current = null;
      setRequests((current) => [fake, ...current]);
      setTracked(fake);
      setSheetOpen(false);
      return;
    }

    setWorking(true);
    let active;
    try {
      active = await ensureSession();
    } catch {
      setError('Connexion impossible. La recharge n’a pas été envoyée : vérifiez votre réseau puis réessayez.');
      setWorking(false);
      return;
    }
    if (!active) {
      expireSession(RECHARGE_NOT_SENT);
      setWorking(false);
      return;
    }
    try {
      const { data, error: rechargeError } = await supabase.functions.invoke('process-recharge', {
        body: {
          amount: amountValue,
          currency: 'CDF',
          operator,
          phone: mobile,
          idempotency_key: idempotencyKey,
        },
        headers: { Authorization: `Bearer ${active.access_token}` },
      });
      if (rechargeError) throw rechargeError;
      requestKey.current = null;
      if (data?.status === 'failed') {
        setError(data.message || 'Le paiement n’a pas abouti. Vérifiez son état avant un nouvel essai.');
      } else {
        setSheetOpen(false);
        setTracked(data?.id ? data : {
          id: null, amount: amountValue, operator, phone: mobile, status: data?.status ?? 'pending', reference: data?.reference,
        });
      }
      await refreshOwnData(profile.id);
    } catch (failure) {
      if (isUnauthorized(failure)) { expireSession(RECHARGE_NOT_SENT); return; }
      requestKey.current = null;
      await refreshOwnData(profile.id).catch(() => {});
      setError('La réponse est incertaine. Chaque nouvelle demande aura une référence distincte; consultez le statut de chaque tentative et ne confirmez que le paiement voulu.');
    } finally {
      setWorking(false);
    }
  }

  const firstName = profile?.full_name?.trim().split(/\s+/)[0];
  const initials = (profile?.full_name ?? 'Pro')
    .trim().split(/\s+/).slice(0, 2).map((part) => part.charAt(0).toUpperCase()).join('');
  const amountValue = Number(amount || 0);
  const amountValid = Number.isInteger(amountValue) && amountValue >= MINIMUM_RECHARGE_CDF;
  const shortfall = Math.max(0, MINIMUM_CDF - balance);
  const progress = walletEligible ? 100 : Math.max(4, Math.min(100, (balance / MINIMUM_CDF) * 100));
  const suggestedPreset = shortfall > 0 ? AMOUNTS.find((preset) => preset >= shortfall) ?? null : null;
  const selectedOperator = OPERATORS.find((item) => item.id === operator) ?? OPERATORS[0];
  const pendingRequests = requests.filter((item) => ACTIVE_STATUSES.has(item.status));
  const pendingTotal = pendingRequests.reduce((sum, item) => sum + Number(item.amount ?? 0), 0);
  const lastCredit = requests.find((item) => item.status === 'success');
  const visibleRequests = requests.filter((item) => (
    filter === 'all'
    || (filter === 'pending' ? ACTIVE_STATUSES.has(item.status) : item.status === filter)
  ));
  const liveTracked = tracked
    ? (tracked.id ? requests.find((item) => item.id === tracked.id) ?? tracked : tracked)
    : null;
  const trackedOperator = OPERATORS.find((item) => item.id === liveTracked?.operator) ?? selectedOperator;

  function openSheet(preset) {
    setError('');
    setNotice('');
    if (preset) setAmount(String(preset));
    else if (!amountValid) setAmount(String(suggestedPreset ?? MINIMUM_RECHARGE_CDF));
    setSheetOpen(true);
  }

  function stepAmount(delta) {
    setAmount(String(Math.max(MINIMUM_RECHARGE_CDF, (amountValid ? amountValue : MINIMUM_RECHARGE_CDF) + delta)));
  }

  function trackRequest(request) {
    setError('');
    setTracked(request);
  }


  // Fige le défilement de la page et ferme avec Échap quand une feuille est ouverte.
  const overlayOpen = sheetOpen || Boolean(tracked);
  useEffect(() => {
    if (!overlayOpen) return undefined;
    const previous = document.body.style.overflow;
    document.body.style.overflow = 'hidden';
    const onKey = (event) => {
      if (event.key !== 'Escape') return;
      setSheetOpen(false);
      setTracked(null);
    };
    window.addEventListener('keydown', onKey);
    return () => {
      document.body.style.overflow = previous;
      window.removeEventListener('keydown', onKey);
    };
  }, [overlayOpen]);

  const signedIn = Boolean(session && profile);
  const loading = authLoading || authorizing;

  return (
    <main className="min-h-[100svh] bg-[#F6F5F1] text-erea-ink">
      {/* En-tête façon application ------------------------------------ */}
      <header className="sticky top-0 z-30 bg-[#F6F5F1]/85 backdrop-blur-xl">
        <div className="mx-auto flex h-[72px] max-w-2xl items-center justify-between gap-3 px-4 sm:px-6">
          {signedIn ? (
            <div className="flex min-w-0 items-center gap-3">
              <span className="grid h-11 w-11 shrink-0 place-items-center rounded-full bg-erea-yellow font-display text-[15px] font-extrabold" aria-hidden="true">
                {initials}
              </span>
              <div className="min-w-0">
                <p className="flex items-center gap-1.5 text-xs font-medium text-erea-muted">
                  Espace Pro
                  <span className="rounded bg-erea-ink px-1.5 py-px text-[9px] font-bold tracking-[0.12em] text-erea-yellow">PRO</span>
                </p>
                <p className="truncate font-display text-lg font-extrabold tracking-tight">
                  {firstName ? `Bonjour, ${firstName}` : 'Bonjour'}
                </p>
              </div>
            </div>
          ) : (
            <Link to="/" aria-label="eREA — retour au site" className="flex items-center gap-2">
              <img src="/logo.png" alt="eREA" className="h-8 w-auto object-contain" />
              <span className="rounded bg-erea-ink px-1.5 py-0.5 text-[10px] font-bold tracking-[0.14em] text-erea-yellow">PRO</span>
            </Link>
          )}

          {signedIn ? (
            <div className="flex shrink-0 items-center gap-2">
              <a
                href="erea-pro://wallet-return"
                aria-label="Ouvrir l’application eREA Pro"
                className="inline-flex h-11 items-center gap-1.5 rounded-full border border-erea-line bg-white px-4 text-[13px] font-semibold transition hover:border-erea-ink/30"
              >
                App <ExternalLink className="h-3.5 w-3.5" aria-hidden="true" />
              </a>
              <button
                type="button"
                onClick={signOut}
                aria-label="Déconnexion"
                className="grid h-11 w-11 place-items-center rounded-full border border-erea-line bg-white text-erea-body transition hover:border-erea-ink/30"
              >
                <LogOut className="h-[18px] w-[18px]" aria-hidden="true" />
              </button>
            </div>
          ) : (
            <span className="inline-flex items-center gap-1.5 rounded-full bg-emerald-50 px-3 py-1.5 text-xs font-semibold text-emerald-800">
              <ShieldCheck className="h-3.5 w-3.5" aria-hidden="true" />
              Accès sécurisé
            </span>
          )}
        </div>
      </header>

      <div className={`mx-auto w-full max-w-2xl px-4 sm:px-6 ${signedIn ? 'pb-36' : 'pb-12'}`}>
        {notice && !overlayOpen ? (
          <div role="status" aria-live="polite" className="mt-2 flex gap-3 rounded-2xl bg-sky-50 p-4 text-sm leading-relaxed text-sky-900 ring-1 ring-sky-200">
            <CheckCircle2 className="mt-0.5 h-4 w-4 shrink-0" aria-hidden="true" />
            <span>{notice}</span>
          </div>
        ) : null}
        {error && !sheetOpen ? (
          <div role="alert" className="mt-2 flex gap-3 rounded-2xl bg-red-50 p-4 text-sm leading-relaxed text-red-900 ring-1 ring-red-200">
            <XCircle className="mt-0.5 h-4 w-4 shrink-0" aria-hidden="true" />
            <span>{error}</span>
          </div>
        ) : null}

        {loading ? (
          <section className="mt-2 space-y-4" aria-live="polite" aria-busy="true">
            <div className="h-64 animate-pulse rounded-[28px] bg-erea-onyx/90" />
            <div className="grid grid-cols-4 gap-2">
              {AMOUNTS.map((preset) => <div key={preset} className="h-14 animate-pulse rounded-2xl bg-white" />)}
            </div>
            <div className="h-56 animate-pulse rounded-[22px] bg-white" />
            <p className="flex items-center justify-center gap-2 text-sm text-erea-muted">
              <span className="h-4 w-4 animate-spin rounded-full border-2 border-erea-line border-t-erea-ink" aria-hidden="true" />
              Vérification de votre accès…
            </p>
          </section>
        ) : !signedIn ? (
          /* Connexion ------------------------------------------------- */
          <section className="mt-4 animate-fade-up overflow-hidden rounded-[28px] bg-white shadow-lift ring-1 ring-erea-line">
            <div className="relative overflow-hidden bg-erea-onyx px-6 py-8 text-white sm:px-8">
              <div className="pointer-events-none absolute -right-20 -top-24 h-60 w-60 rounded-full bg-[radial-gradient(circle,rgba(255,204,0,0.35),transparent_70%)]" aria-hidden="true" />
              <span className="relative grid h-14 w-14 place-items-center rounded-2xl bg-erea-yellow text-erea-ink">
                <LockKeyhole className="h-6 w-6" aria-hidden="true" />
              </span>
              <h1 className="relative mt-6 font-display text-[1.75rem] font-extrabold leading-tight tracking-tight text-white">
                Votre compte eREA Pro
              </h1>
              <p className="relative mt-2 max-w-md text-sm leading-relaxed text-white/70">
                Connectez-vous avec le compte Google associé à votre profil Pro pour consulter et recharger votre compte de règlement.
              </p>
            </div>
            <div className="px-6 py-6 sm:px-8">
              <button type="button" onClick={signIn} className="flex h-14 w-full items-center justify-center gap-3 rounded-2xl bg-erea-yellow text-base font-bold text-erea-ink transition hover:bg-erea-yellowDeep active:scale-[0.98]">
                <GoogleMark />
                Continuer avec Google
              </button>
              <ul className="mt-6 space-y-3 text-sm text-erea-body">
                {['Connexion chiffrée et vérifiée', 'Aucun code PIN ne vous sera demandé', 'Seules vos propres opérations sont visibles'].map((item) => (
                  <li key={item} className="flex items-center gap-2.5">
                    <Check className="h-4 w-4 shrink-0 text-emerald-600" aria-hidden="true" />
                    {item}
                  </li>
                ))}
              </ul>
            </div>
          </section>
        ) : (
          <>
            {/* Carte solde ------------------------------------------- */}
            <section
              aria-label="Compte de règlement"
              className="relative mt-1 animate-fade-up overflow-hidden rounded-[28px] bg-erea-onyx p-5 text-white shadow-ticket sm:p-6"
            >
              <div className="pointer-events-none absolute -right-20 -top-24 h-60 w-60 rounded-full bg-[radial-gradient(circle,rgba(255,204,0,0.35),transparent_70%)]" aria-hidden="true" />
              <div className="relative">
                <div className="flex items-center justify-between gap-3">
                  <p className="whitespace-nowrap text-[11px] font-semibold uppercase tracking-[0.14em] text-erea-mutedDark">Compte de règlement</p>
                  <span className={`inline-flex items-center gap-1.5 whitespace-nowrap rounded-full px-2.5 py-1 text-[11px] font-bold ${walletEligible ? 'bg-emerald-400/15 text-emerald-300' : 'bg-erea-yellow/15 text-erea-yellow'}`}>
                    <span className={`h-1.5 w-1.5 rounded-full bg-current ${walletEligible ? '' : 'animate-pulse-dot'}`} aria-hidden="true" />
                    {walletEligible ? 'Actif' : 'Recharge requise'}
                  </span>
                </div>
                <p className="mt-3 flex items-baseline gap-2 font-display font-extrabold">
                  <span className="text-[2.75rem] leading-none tracking-[-0.04em] sm:text-5xl">{formatNumber(balance)}</span>
                  <span className="text-lg font-bold text-erea-mutedDark">CDF</span>
                </p>
                <div
                  className="mt-5 h-2 overflow-hidden rounded-full bg-white/10"
                  role="progressbar"
                  aria-label={`Progression vers le minimum de ${formatCdf(MINIMUM_CDF)}`}
                  aria-valuemin={0}
                  aria-valuemax={100}
                  aria-valuenow={Math.round(progress)}
                >
                  <div className={`h-full rounded-full transition-all duration-700 ease-cubic ${walletEligible ? 'bg-emerald-400' : 'bg-erea-yellow'}`} style={{ width: `${progress}%` }} />
                </div>
                <div className="mt-2 flex justify-between text-[11px] font-medium text-erea-mutedDark">
                  <span>Solde actuel</span>
                  <span>Minimum {formatCdf(MINIMUM_CDF)}</span>
                </div>
                <p className="mt-4 rounded-2xl bg-white/[0.07] px-3.5 py-3 text-[13px] leading-relaxed text-white/90">
                  {walletEligible ? (
                    <>Vous pouvez recevoir des commandes. <strong className="text-erea-yellow">Activez votre disponibilité dans l’app.</strong></>
                  ) : (
                    <>Ajoutez au moins <strong className="text-erea-yellow">{formatCdf(shortfall)}</strong> pour recevoir de nouvelles commandes.</>
                  )}
                </p>
              </div>
            </section>

            {/* Recharge rapide --------------------------------------- */}
            <section className="mt-6" aria-labelledby="quick-title">
              <div className="flex items-baseline justify-between">
                <h2 id="quick-title" className="font-display text-base font-extrabold tracking-tight">Recharge rapide</h2>
                <span className="text-xs text-erea-muted">Min. {formatCdf(MINIMUM_RECHARGE_CDF)}</span>
              </div>
              <div className="mt-3 grid grid-cols-4 gap-2">
                {AMOUNTS.map((preset) => {
                  const suggested = preset === suggestedPreset;
                  return (
                    <button
                      key={preset}
                      type="button"
                      onClick={() => openSheet(preset)}
                      aria-label={`Recharger ${formatCdf(preset)}`}
                      className={`relative h-[58px] rounded-2xl border font-display text-[15px] font-extrabold transition active:scale-95 ${suggested ? 'border-erea-ink bg-erea-yellowSoft' : 'border-erea-line bg-white hover:border-erea-ink/30'}`}
                    >
                      {preset / 1000}k
                      <span className="block font-sans text-[10px] font-semibold text-erea-muted">CDF</span>
                      {suggested ? (
                        <span className="absolute -top-2 left-1/2 -translate-x-1/2 whitespace-nowrap rounded-full bg-erea-ink px-1.5 py-px font-sans text-[9px] font-bold tracking-wide text-erea-yellow">
                          CONSEILLÉ
                        </span>
                      ) : null}
                    </button>
                  );
                })}
              </div>
            </section>

            {/* Indicateurs ------------------------------------------- */}
            <section className="mt-4 grid grid-cols-2 gap-2.5">
              <div className="rounded-[20px] border border-[#ECEAE4] bg-white p-3.5">
                <p className="flex items-center gap-1.5 text-xs font-medium text-erea-muted"><span className="h-2 w-2 rounded-full bg-sky-600" aria-hidden="true" />En attente</p>
                <p className="mt-1.5 font-display text-lg font-extrabold tracking-tight">{pendingRequests.length ? formatCdf(pendingTotal) : '—'}</p>
                <p className="text-[11px] text-erea-muted">{pendingRequests.length} demande{pendingRequests.length > 1 ? 's' : ''}</p>
              </div>
              <div className="rounded-[20px] border border-[#ECEAE4] bg-white p-3.5">
                <p className="flex items-center gap-1.5 text-xs font-medium text-erea-muted"><span className="h-2 w-2 rounded-full bg-emerald-600" aria-hidden="true" />Dernier crédit</p>
                <p className="mt-1.5 font-display text-lg font-extrabold tracking-tight">{lastCredit ? formatCdf(lastCredit.amount) : '—'}</p>
                <p className="truncate text-[11px] text-erea-muted">{lastCredit ? formatDate(lastCredit.updated_at ?? lastCredit.created_at) : 'Aucun pour le moment'}</p>
              </div>
            </section>

            {/* Activité ---------------------------------------------- */}
            <section className="mt-6" aria-labelledby="activity-title">
              <div className="flex items-center justify-between">
                <h2 id="activity-title" className="font-display text-base font-extrabold tracking-tight">Activité</h2>
                <button
                  type="button"
                  onClick={() => profile && refreshOwnData(profile.id).catch(() => setError('Actualisation impossible. Réessayez.'))}
                  aria-label="Actualiser l’activité"
                  className="-mr-2 grid h-11 w-11 place-items-center rounded-full text-erea-body transition hover:bg-white"
                >
                  <RefreshCw className="h-[18px] w-[18px]" aria-hidden="true" />
                </button>
              </div>
              <div className="-mx-4 flex gap-1.5 overflow-x-auto px-4 pb-1 [scrollbar-width:none] sm:mx-0 sm:px-0">
                {FILTERS.map(([key, label]) => (
                  <button
                    key={key}
                    type="button"
                    onClick={() => setFilter(key)}
                    aria-pressed={filter === key}
                    className={`h-9 shrink-0 rounded-full border px-3.5 text-[13px] font-semibold transition ${filter === key ? 'border-erea-ink bg-erea-ink text-white' : 'border-erea-line bg-white text-erea-body hover:border-erea-ink/30'}`}
                  >
                    {label}
                  </button>
                ))}
              </div>
              <div className="mt-3 rounded-[22px] border border-[#ECEAE4] bg-white px-3.5">
                {visibleRequests.length === 0 ? (
                  <p className="py-6 text-center text-[13px] text-erea-muted">
                    {requests.length === 0 ? 'Aucune recharge pour le moment.' : 'Aucune demande dans cette catégorie.'}
                  </p>
                ) : (
                  <ul className="divide-y divide-[#F0EEE9]">
                    {visibleRequests.map((request) => (
                      <RechargeRow
                        key={request.id}
                        request={request}
                        checking={checkingRequests.has(request.id)}
                        onCheck={() => trackRequest(request)}
                      />
                    ))}
                  </ul>
                )}
              </div>
              {hasMoreRequests ? (
                <button type="button" onClick={loadMoreRequests} disabled={loadingMoreRequests} className="mt-3 h-12 w-full rounded-2xl border border-erea-line bg-white text-sm font-semibold transition hover:border-erea-ink/30 disabled:opacity-60">
                  {loadingMoreRequests ? 'Chargement…' : 'Afficher les demandes précédentes'}
                </button>
              ) : null}
            </section>

            <p className="mx-2 mt-5 flex gap-2 text-xs leading-relaxed text-erea-body">
              <ShieldCheck className="mt-px h-4 w-4 shrink-0 text-emerald-700" aria-hidden="true" />
              eREA ne vous demandera jamais votre code PIN. Ce compte sert au règlement des commissions : il ne peut être ni retiré ni transféré.
            </p>
          </>
        )}

        <footer className="mt-8 text-center text-[11px] leading-relaxed text-erea-muted">
          <p>Connexion protégée par Google et Supabase · Paiements traités par Flexpaie.</p>
          <p className="mt-1">
            <Link to="/" className="font-semibold text-erea-ink underline underline-offset-2">Site eREA</Link>
            {' · '}
            <Link to="/contact" className="font-semibold text-erea-ink underline underline-offset-2">Besoin d’aide ?</Link>
          </p>
        </footer>
      </div>

      {/* Barre d’action fixe ------------------------------------------ */}
      {signedIn && !loading ? (
        <div className="fixed inset-x-0 bottom-0 z-20 bg-gradient-to-t from-[#F6F5F1] from-70% to-transparent pt-4">
          <div className="mx-auto max-w-2xl px-4 pb-[max(1.25rem,env(safe-area-inset-bottom))] sm:px-6">
            <button
              type="button"
              onClick={() => openSheet()}
              className="flex h-[58px] w-full items-center justify-center gap-2.5 rounded-[20px] bg-erea-yellow text-base font-bold shadow-[0_14px_30px_-14px_rgba(232,180,0,0.9)] transition hover:bg-erea-yellowDeep active:scale-[0.98]"
            >
              <Plus className="h-5 w-5" strokeWidth={2.4} aria-hidden="true" />
              Recharger mon compte
            </button>
          </div>
        </div>
      ) : null}

      {/* Feuille de recharge ------------------------------------------ */}
      {sheetOpen ? (
        <div className="fixed inset-0 z-40 flex animate-fade-in items-end justify-center bg-erea-ink/50 sm:items-center sm:p-6">
          <button type="button" aria-label="Fermer" onClick={() => setSheetOpen(false)} className="absolute inset-0 cursor-default" />
          <div
            role="dialog"
            aria-modal="true"
            aria-labelledby="sheet-title"
            className="relative max-h-[94svh] w-full max-w-lg animate-sheet-up overflow-y-auto rounded-t-[28px] bg-white px-5 pb-[max(1.5rem,env(safe-area-inset-bottom))] pt-2.5 shadow-2xl sm:animate-fade-up sm:rounded-[28px] sm:pt-5"
          >
            <div className="mx-auto mb-2.5 h-[5px] w-10 rounded-full bg-[#DCD9D2] sm:hidden" aria-hidden="true" />
            <div className="flex items-center justify-between">
              <h2 id="sheet-title" className="font-display text-xl font-extrabold tracking-tight">Recharger</h2>
              <button type="button" onClick={() => setSheetOpen(false)} aria-label="Fermer" className="-mr-2.5 grid h-11 w-11 place-items-center rounded-full text-erea-body hover:bg-erea-sand">
                <X className="h-5 w-5" aria-hidden="true" />
              </button>
            </div>

            <form onSubmit={startRecharge} noValidate>
              <div className="mt-2 flex items-center gap-2 rounded-[22px] bg-[#F6F5F1] p-2.5">
                <button type="button" onClick={() => stepAmount(-5000)} aria-label="Moins 5 000 CDF" disabled={amountValue <= MINIMUM_RECHARGE_CDF} className="grid h-12 w-12 shrink-0 place-items-center rounded-2xl border border-erea-line bg-white text-erea-ink transition active:scale-95 disabled:opacity-40">
                  <Minus className="h-5 w-5" aria-hidden="true" />
                </button>
                <div className="min-w-0 flex-1 text-center">
                  <label className="sr-only" htmlFor="recharge-amount">Montant en CDF</label>
                  <div className="flex items-baseline justify-center gap-1.5">
                    <input
                      id="recharge-amount"
                      inputMode="numeric"
                      autoComplete="off"
                      value={amount ? formatNumber(Number(amount)) : ''}
                      onChange={(event) => setAmount(event.target.value.replace(/[^0-9]/g, '').slice(0, 9))}
                      placeholder="15 000"
                      className="min-w-0 bg-transparent text-center font-display text-[2rem] font-extrabold leading-tight tracking-[-0.04em] text-erea-ink outline-none placeholder:text-erea-muted/40"
                      style={{ width: `${Math.max(5, amount ? formatNumber(Number(amount)).length : 6) + 0.5}ch` }}
                    />
                    <span className="text-sm font-bold text-erea-muted">CDF</span>
                  </div>
                  <p className={`mt-0.5 text-xs font-semibold ${!amountValid ? 'text-red-700' : balance + amountValue >= MINIMUM_CDF ? 'text-emerald-700' : 'text-amber-700'}`} aria-live="polite">
                    {amountValid ? `Nouveau solde : ${formatCdf(balance + amountValue)}` : `Minimum ${formatCdf(MINIMUM_RECHARGE_CDF)}`}
                  </p>
                </div>
                <button type="button" onClick={() => stepAmount(5000)} aria-label="Plus 5 000 CDF" className="grid h-12 w-12 shrink-0 place-items-center rounded-2xl border border-erea-line bg-white text-erea-ink transition active:scale-95">
                  <Plus className="h-5 w-5" aria-hidden="true" />
                </button>
              </div>
              <div className="mt-2.5 grid grid-cols-4 gap-1.5">
                {AMOUNTS.map((preset) => (
                  <button
                    key={preset}
                    type="button"
                    onClick={() => setAmount(String(preset))}
                    aria-pressed={amountValue === preset}
                    className={`h-10 rounded-xl border text-[13px] font-bold transition ${amountValue === preset ? 'border-erea-ink bg-erea-yellowSoft' : 'border-erea-line bg-white hover:border-erea-ink/30'}`}
                  >
                    {formatNumber(preset)}
                  </button>
                ))}
              </div>

              <fieldset className="mt-5">
                <legend className="text-xs font-bold uppercase tracking-[0.06em] text-erea-muted">Payer avec</legend>
                <div className="mt-2 grid grid-cols-4 gap-2">
                  {OPERATORS.map((item) => {
                    const selected = operator === item.id;
                    return (
                      <label
                        key={item.id}
                        className={`flex cursor-pointer flex-col items-center gap-1.5 rounded-2xl px-1 pb-2 pt-2.5 text-center transition has-[:focus-visible]:ring-4 has-[:focus-visible]:ring-erea-yellow/50 ${selected ? 'bg-erea-yellowSoft ring-2 ring-erea-ink' : 'bg-white ring-1 ring-erea-line hover:ring-erea-ink/30'}`}
                      >
                        <input className="sr-only" type="radio" name="operator" value={item.id} checked={selected} onChange={() => setOperator(item.id)} />
                        <OperatorBadge operator={item} size="h-9 w-9" />
                        <span className="text-[11px] font-bold leading-tight">{item.name}</span>
                      </label>
                    );
                  })}
                </div>
              </fieldset>

              <label className="mt-4 flex h-[58px] items-center gap-3 rounded-2xl border border-erea-line px-3.5 focus-within:border-erea-ink/50 focus-within:ring-4 focus-within:ring-erea-yellow/25">
                <Smartphone className="h-5 w-5 shrink-0 text-erea-muted" aria-hidden="true" />
                <span className="min-w-0 flex-1">
                  <span className="block text-[11px] font-semibold text-erea-muted">Numéro {selectedOperator.name} à débiter</span>
                  <input
                    type="tel"
                    inputMode="tel"
                    autoComplete="tel"
                    placeholder="+243 8XX XXX XXX"
                    value={phone}
                    onChange={(event) => setPhone(event.target.value)}
                    className="w-full bg-transparent text-base font-semibold text-erea-ink outline-none placeholder:font-normal placeholder:text-erea-muted/60"
                  />
                </span>
              </label>

              {error ? (
                <p role="alert" className="mt-3 flex gap-2 rounded-xl bg-red-50 p-3 text-[13px] leading-relaxed text-red-900">
                  <XCircle className="mt-0.5 h-4 w-4 shrink-0" aria-hidden="true" />
                  {error}
                </p>
              ) : null}

              <button
                type="submit"
                disabled={working || !amountValid}
                className="mt-4 flex h-[58px] w-full items-center justify-center gap-2 rounded-[20px] bg-erea-yellow text-base font-bold transition hover:bg-erea-yellowDeep active:scale-[0.98] disabled:cursor-not-allowed disabled:opacity-50"
              >
                {working ? (
                  <>
                    <span className="h-4 w-4 animate-spin rounded-full border-2 border-erea-ink/25 border-t-erea-ink" aria-hidden="true" />
                    Envoi de la demande…
                  </>
                ) : amountValid ? `Payer ${formatCdf(amountValue)}` : 'Choisissez un montant'}
              </button>
              <p className="mt-2.5 text-center text-[11px] leading-relaxed text-erea-muted">
                Vous confirmerez avec votre code {selectedOperator.name} sur votre téléphone. Une demande en attente ne bloque pas une nouvelle tentative.
              </p>
            </form>
          </div>
        </div>
      ) : null}

      {/* Suivi du paiement -------------------------------------------- */}
      {liveTracked ? (
        <div className="fixed inset-0 z-50 flex animate-fade-in items-stretch justify-center bg-erea-ink/60 sm:items-center sm:p-6">
          <PaymentTracker
            request={liveTracked}
            operator={trackedOperator}
            balance={balance}
            eligible={walletEligible}
            shortfall={shortfall}
            checking={Boolean(liveTracked.id) && checkingRequests.has(liveTracked.id)}
            onCheck={() => liveTracked.id && checkRequest(liveTracked.id)}
            onClose={() => setTracked(null)}
            onRetry={() => { setTracked(null); openSheet(Number(liveTracked.amount)); }}
          />
        </div>
      ) : null}
    </main>
  );
}

const FILTERS = [['all', 'Tout'], ['pending', 'En attente'], ['success', 'Confirmées'], ['failed', 'Échouées']];

function formatNumber(value) {
  return new Intl.NumberFormat('fr-CD', { maximumFractionDigits: 0 }).format(Number(value ?? 0));
}

function OperatorBadge({ operator, size = 'h-10 w-10' }) {
  return (
    <span
      className={`grid ${size} shrink-0 place-items-center rounded-xl text-sm font-extrabold text-white`}
      style={{ backgroundColor: operator?.color ?? '#35353B' }}
      aria-hidden="true"
    >
      {(operator?.name ?? '?').charAt(0)}
    </span>
  );
}

function PaymentTracker({ request, operator, balance, eligible, shortfall, checking, onCheck, onClose, onRetry }) {
  const status = request.status;
  const amountLabel = formatCdf(request.amount);
  const phoneLabel = request.phone ? `+${String(request.phone).replace(/^\+/, '')}` : 'votre numéro';
  const panel = 'flex w-full max-w-md flex-col overflow-y-auto px-5 pb-[max(1.5rem,env(safe-area-inset-bottom))] sm:max-h-[94svh] sm:rounded-[28px]';

  if (status === 'success') {
    return (
      <section role="dialog" aria-modal="true" aria-labelledby="track-title" className={`${panel} bg-white pt-14 sm:pt-10`}>
        <div className="mx-auto grid h-[120px] w-[120px] animate-pop place-items-center rounded-full bg-emerald-50">
          <span className="grid h-[84px] w-[84px] place-items-center rounded-full bg-emerald-500 text-white">
            <Check className="h-10 w-10" strokeWidth={2.8} aria-hidden="true" />
          </span>
        </div>
        <p className="mt-6 text-center text-sm font-semibold text-erea-muted">Recharge confirmée</p>
        <h2 id="track-title" className="mt-0.5 text-center font-display text-[2.5rem] font-extrabold tracking-[-0.04em]">+{amountLabel}</h2>
        <dl className="mt-6 divide-y divide-[#F0EEE9] rounded-[22px] border border-[#ECEAE4] px-4 text-sm">
          <div className="flex justify-between gap-4 py-3"><dt className="text-erea-muted">Nouveau solde</dt><dd className="font-bold">{formatCdf(balance)}</dd></div>
          <div className="flex justify-between gap-4 py-3"><dt className="text-erea-muted">Payé via</dt><dd className="font-bold">{operator?.name}</dd></div>
          {request.reference ? (
            <div className="flex justify-between gap-4 py-3"><dt className="text-erea-muted">Référence</dt><dd className="truncate font-mono text-[13px] font-bold">{request.reference}</dd></div>
          ) : null}
        </dl>
        <p className={`mt-3.5 rounded-2xl px-3.5 py-3 text-[13px] font-medium leading-relaxed ${eligible ? 'bg-emerald-50 text-emerald-900' : 'bg-amber-50 text-amber-900'}`}>
          {eligible
            ? 'Votre compte est actif : vous pouvez de nouveau recevoir des commandes.'
            : `Il manque encore ${formatCdf(shortfall)} pour recevoir des commandes.`}
        </p>
        <div className="mt-auto flex flex-col gap-2.5 pt-8">
          <a href="erea-pro://wallet-return" className="flex h-14 items-center justify-center gap-2 rounded-[20px] bg-erea-ink text-[15px] font-bold text-white">
            Retourner dans eREA Pro <ExternalLink className="h-4 w-4" aria-hidden="true" />
          </a>
          <button type="button" onClick={onClose} className="h-[52px] rounded-[20px] border border-erea-line text-[15px] font-semibold">Voir mon compte</button>
        </div>
      </section>
    );
  }

  if (status === 'failed') {
    return (
      <section role="dialog" aria-modal="true" aria-labelledby="track-title" className={`${panel} bg-white pt-14 sm:pt-10`}>
        <div className="mx-auto grid h-[120px] w-[120px] animate-pop place-items-center rounded-full bg-red-50">
          <span className="grid h-[84px] w-[84px] place-items-center rounded-full bg-red-500 text-white">
            <X className="h-10 w-10" strokeWidth={2.8} aria-hidden="true" />
          </span>
        </div>
        <h2 id="track-title" className="mt-6 text-center font-display text-2xl font-extrabold tracking-tight">Paiement non abouti</h2>
        <p className="mx-2 mt-2 text-center text-sm leading-relaxed text-erea-muted">
          {request.message || `La demande de ${amountLabel} n’a pas été validée. Aucun montant n’a été crédité.`}
        </p>
        <div className="mt-auto flex flex-col gap-2.5 pt-8">
          <button type="button" onClick={onRetry} className="h-14 rounded-[20px] bg-erea-yellow text-[15px] font-bold">Réessayer</button>
          <button type="button" onClick={onClose} className="h-[52px] rounded-[20px] border border-erea-line text-[15px] font-semibold">Fermer</button>
        </div>
      </section>
    );
  }

  return (
    <section role="dialog" aria-modal="true" aria-labelledby="track-title" className={`${panel} bg-erea-onyx pt-5 text-white`}>
      <div className="flex items-center justify-between">
        <span className="truncate text-[13px] font-semibold text-erea-mutedDark">{request.reference ? `Réf. ${request.reference}` : 'Demande envoyée'}</span>
        <button type="button" onClick={onClose} aria-label="Réduire" className="-mr-2.5 grid h-11 w-11 place-items-center rounded-full text-white hover:bg-white/10">
          <X className="h-5 w-5" aria-hidden="true" />
        </button>
      </div>
      <div className="mt-6 grid place-items-center">
        <div className="grid h-[168px] w-[168px] animate-breathe place-items-center rounded-full bg-erea-yellow/[0.07]">
          <div className="grid h-[124px] w-[124px] place-items-center rounded-full bg-erea-yellow/[0.13]">
            <div className="grid h-20 w-20 place-items-center rounded-[26px] bg-erea-yellow text-erea-ink">
              <Smartphone className="h-9 w-9" aria-hidden="true" />
            </div>
          </div>
        </div>
      </div>
      <h2 id="track-title" className="mt-6 text-center font-display text-2xl font-extrabold tracking-tight text-white">
        {status === 'unknown' ? 'Nous vérifions votre paiement' : 'Confirmez sur votre téléphone'}
      </h2>
      <p className="mx-2 mt-2 text-center text-sm leading-relaxed text-white/70" aria-live="polite">
        {status === 'unknown'
          ? 'Ne payez pas une seconde fois : le statut s’affichera ici dès que l’opérateur aura répondu.'
          : <>Une demande de <strong className="text-white">{amountLabel}</strong> a été envoyée au {phoneLabel}. Validez-la avec votre code {operator?.name}.</>}
      </p>
      <ol className="mt-6 divide-y divide-white/[0.08] rounded-[22px] bg-white/5 px-4">
        <li className="flex items-center gap-3 py-3 text-sm font-semibold">
          <span className="grid h-[26px] w-[26px] place-items-center rounded-full bg-emerald-500"><Check className="h-3.5 w-3.5" strokeWidth={3} aria-hidden="true" /></span>
          Demande envoyée
        </li>
        <li className="flex items-center gap-3 py-3 text-sm font-semibold">
          <span className="grid h-[26px] w-[26px] place-items-center rounded-full border-2 border-erea-yellow"><span className="h-2 w-2 animate-pulse-dot rounded-full bg-erea-yellow" /></span>
          Validation {operator?.name}
          <span className="ml-auto text-xs text-erea-yellow">En cours…</span>
        </li>
        <li className="flex items-center gap-3 py-3 text-sm font-semibold text-white/50">
          <span className="h-[26px] w-[26px] rounded-full border-2 border-white/20" aria-hidden="true" />
          Crédit de votre compte
        </li>
      </ol>
      <div className="mt-auto flex flex-col gap-2.5 pt-8">
        <button
          type="button"
          onClick={onCheck}
          disabled={checking || !request.id}
          className="flex h-14 items-center justify-center gap-2 rounded-[20px] bg-erea-yellow text-[15px] font-bold text-erea-ink transition active:scale-[0.98] disabled:opacity-60"
        >
          {checking ? <RefreshCw className="h-4 w-4 animate-spin" aria-hidden="true" /> : null}
          {checking ? 'Vérification…' : 'J’ai validé, vérifier le paiement'}
        </button>
        <p className="text-center text-xs text-erea-mutedDark">Vérification automatique toutes les 20 secondes</p>
      </div>
    </section>
  );
}

export function GoogleMark() {
  return (
    <svg viewBox="0 0 24 24" className="h-5 w-5" aria-hidden="true">
      <path fill="#4285F4" d="M23.5 12.3c0-.8-.1-1.6-.2-2.3H12v4.4h6.5a5.6 5.6 0 0 1-2.4 3.6v3h3.9c2.2-2.1 3.5-5.1 3.5-8.7Z" />
      <path fill="#34A853" d="M12 24c3.2 0 6-1.1 8-2.9l-3.9-3c-1.1.7-2.5 1.2-4.1 1.2-3.1 0-5.8-2.1-6.7-5H1.3v3.1A12 12 0 0 0 12 24Z" />
      <path fill="#FBBC05" d="M5.3 14.3a7.2 7.2 0 0 1 0-4.6V6.6h-4a12 12 0 0 0 0 10.8l4-3.1Z" />
      <path fill="#EA4335" d="M12 4.8c1.8 0 3.3.6 4.6 1.8l3.4-3.4A12 12 0 0 0 1.3 6.6l4 3.1c.9-2.9 3.6-4.9 6.7-4.9Z" />
    </svg>
  );
}

function RechargeRow({ request, checking, onCheck }) {
  const status = statusFor(request);
  const operator = OPERATORS.find((item) => item.id === request.operator);
  const active = ACTIVE_STATUSES.has(request.status);
  return (
    <li className="flex items-start gap-3 py-3">
      <OperatorBadge operator={operator ?? { name: request.operator }} />
      <div className="min-w-0 flex-1">
        <div className="flex items-center justify-between gap-2">
          <p className="text-[15px] font-bold">{formatCdf(request.amount)}</p>
          <span className={`inline-flex shrink-0 items-center gap-1 rounded-full px-2 py-1 text-[11px] font-bold ring-1 ring-inset ${status.className}`}>
            {status.label}
          </span>
        </div>
        <p className="mt-0.5 truncate text-xs text-erea-muted">{operator?.name ?? request.operator} · {formatDate(request.created_at)}</p>
        <p className="mt-0.5 truncate font-mono text-[11px] text-erea-muted/80">{request.reference}</p>
        {active ? (
          <button
            type="button"
            onClick={onCheck}
            className="mt-2 inline-flex h-9 w-full items-center justify-center gap-1.5 rounded-xl border border-erea-line bg-[#FAFAF8] text-xs font-semibold transition hover:border-erea-ink/30"
          >
            <RefreshCw className={`h-3.5 w-3.5 ${checking ? 'animate-spin' : ''}`} aria-hidden="true" />
            Suivre ce paiement
          </button>
        ) : null}
      </div>
    </li>
  );
}
