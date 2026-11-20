import { useCallback, useEffect, useRef, useState } from 'react';
import { db } from '../backend.js';

/**
 * Chargement distant avec reprise automatique.
 *
 * - `pollMs` : rafraîchissement de secours borné (30 s par défaut).
 * - `realtime` : liste explicite de tables à écouter (jamais `*` sur tout le
 *   schéma). La clé est normalisée pour éviter de recréer l'abonnement à
 *   chaque rendu.
 * - `erea:refresh` : événement global déclenché depuis la palette de commandes.
 */
export function useRemote(load, deps = [], options = {}) {
  const { pollMs = 30000, realtime = null, enabled = true } = options;
  const [data, setData] = useState(null);
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(true);
  const [updatedAt, setUpdatedAt] = useState(null);
  const [refreshToken, setRefreshToken] = useState(0);
  const loadRef = useRef(load);
  const requestSequence = useRef(0);
  loadRef.current = load;
  const realtimeKey = Array.isArray(realtime) ? realtime.join(',') : '';

  const run = useCallback(async () => {
    const requestId = ++requestSequence.current;
    setLoading(true);
    try {
      const result = await loadRef.current();
      if (requestId !== requestSequence.current) return;
      setData(result);
      setError('');
      setUpdatedAt(new Date());
    } catch (exception) {
      if (requestId !== requestSequence.current) return;
      setError(exception?.message ?? 'Chargement impossible.');
    } finally {
      if (requestId === requestSequence.current) setLoading(false);
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, deps);

  useEffect(() => {
    if (!enabled) return undefined;
    let disposed = false;
    let poll;
    let debounce;

    const safeRun = () => {
      if (!disposed) run();
    };

    const refreshVisible = () => {
      if (document.visibilityState === 'visible') safeRun();
    };

    safeRun();
    if (pollMs > 0) poll = window.setInterval(refreshVisible, pollMs);
    document.addEventListener('visibilitychange', refreshVisible);
    window.addEventListener('erea:refresh', safeRun);
    window.addEventListener('focus', safeRun);

    let channel;
    const tables = realtimeKey ? realtimeKey.split(',').filter(Boolean) : [];
    if (tables.length) {
      channel = db.channel(`admin:${crypto.randomUUID()}`);
      tables.forEach((table) => {
        channel.on('postgres_changes', { event: '*', schema: 'public', table }, () => {
          window.clearTimeout(debounce);
          debounce = window.setTimeout(safeRun, 600);
        });
      });
      channel.subscribe((status) => {
        if (status === 'CHANNEL_ERROR' || status === 'TIMED_OUT') {
          db.removeChannel(channel);
        }
      });
    }

    return () => {
      disposed = true;
      requestSequence.current += 1;
      window.clearTimeout(debounce);
      if (poll) window.clearInterval(poll);
      document.removeEventListener('visibilitychange', refreshVisible);
      window.removeEventListener('erea:refresh', safeRun);
      window.removeEventListener('focus', safeRun);
      if (channel) db.removeChannel(channel);
    };
  }, [run, pollMs, enabled, realtimeKey, refreshToken]);

  const reload = useCallback(() => {
    setRefreshToken((token) => token + 1);
  }, []);

  return { data, error, loading, reload, updatedAt };
}
