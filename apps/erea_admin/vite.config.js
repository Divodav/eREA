import { defineConfig, loadEnv } from 'vite';
import react from '@vitejs/plugin-react';
import path from 'path';

const productionSupabaseHost = 'jlhxekawyooctjoigbbe.supabase.co';

export function validatePublicSupabaseKey(key) {
  if (typeof key !== 'string' || !key) {
    throw new Error('Production Admin builds require the public Supabase URL and key.');
  }
  if (key.startsWith('sb_secret_')) {
    throw new Error('A Supabase secret key cannot be embedded in a browser build.');
  }
  if (key.startsWith('sb_publishable_')) {
    if (key.length <= 'sb_publishable_'.length) {
      throw new Error('Production Admin builds require a valid publishable Supabase key.');
    }
    return;
  }

  const segments = key.split('.');
  if (segments.length !== 3) {
    throw new Error('Browser builds accept only an anon or publishable Supabase key.');
  }
  try {
    const header = JSON.parse(Buffer.from(segments[0], 'base64url').toString('utf8'));
    const payload = JSON.parse(Buffer.from(segments[1], 'base64url').toString('utf8'));
    if (!['HS256', 'ES256', 'RS256'].includes(header.alg) || payload.role !== 'anon') {
      throw new Error('non-public JWT');
    }
  } catch {
    throw new Error('Browser builds accept only an anon or publishable Supabase key.');
  }
}

export function validateProductionEnvironment(env) {
  if (env.VITE_APP_ENV !== 'production') {
    throw new Error('Production Admin builds require VITE_APP_ENV=production.');
  }
  if (!env.VITE_SUPABASE_URL || !env.VITE_SUPABASE_ANON_KEY) {
    throw new Error('Production Admin builds require the public Supabase URL and key.');
  }

  let url;
  try {
    url = new URL(env.VITE_SUPABASE_URL);
  } catch {
    throw new Error('Production Admin Supabase URL is invalid.');
  }
  if (url.protocol !== 'https:' || url.hostname !== productionSupabaseHost) {
    throw new Error('Production Admin builds must target the provisioned REA PROD Supabase project over HTTPS.');
  }

  validatePublicSupabaseKey(env.VITE_SUPABASE_ANON_KEY);
}

export default defineConfig(({ mode, isPreview }) => {
  const env = loadEnv(mode, process.cwd(), 'VITE_');
  if (env.VITE_SUPABASE_ANON_KEY) {
    validatePublicSupabaseKey(env.VITE_SUPABASE_ANON_KEY);
  }
  if (env.VITE_APP_ENV === 'production' && !isPreview) {
    validateProductionEnvironment(env);
  }

  return {
    plugins: [react()],
    resolve: {
      alias: {
        '@': path.resolve(__dirname, './src'),
      },
    },
    server: {
      port: 3000,
      open: false,
    },
    build: {
      outDir: 'dist',
      sourcemap: false,
      rollupOptions: {
        output: {
          manualChunks: {
            vendor: ['react', 'react-dom', 'react-router-dom'],
            supabase: ['@supabase/supabase-js'],
            icons: ['lucide-react'],
          },
        },
      },
    },
  };
});
