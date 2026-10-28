import React, { useCallback, useEffect, useState } from 'react';
import { db } from '../backend.js';

export function useRemote(load, deps = []) {
  const [data, setData] = useState(null);
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(true);

  const reload = useCallback(async () => {
    setLoading(true);
    try {
      const result = await load();
      setData(result);
      setError('');
    } catch (e) {
      setError(e.message ?? 'Chargement impossible.');
    } finally {
      setLoading(false);
    }
  }, deps);

  useEffect(() => {
    let disposed = false;
    let debounce;

    const refreshVisible = () => {
      if (!disposed && document.visibilityState === 'visible') {
        reload();
      }
    };

    reload();
    const poll = window.setInterval(refreshVisible, 15000);
    document.addEventListener('visibilitychange', refreshVisible);

    const channel = db.channel('admin:' + crypto.randomUUID())
      .on('postgres_changes', { event: '*', schema: 'public' }, () => {
        clearTimeout(debounce);
        debounce = setTimeout(() => !disposed && reload(), 500);
      })
      .subscribe((status) => {
        if (status === 'CHANNEL_ERROR' || status === 'TIMED_OUT') {
          db.removeChannel(channel);
        }
      });

    return () => {
      disposed = true;
      clearTimeout(debounce);
      window.clearInterval(poll);
      document.removeEventListener('visibilitychange', refreshVisible);
      db.removeChannel(channel);
    };
  }, [reload]);

  return { data, error, loading, reload };
}
