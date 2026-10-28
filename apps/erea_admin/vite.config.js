import { defineConfig, loadEnv } from 'vite';
import react from '@vitejs/plugin-react';
import path from 'path';

const productionSupabaseHost = 'jlhxekawyooctjoigbbe.supabase.co';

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

  const key = env.VITE_SUPABASE_ANON_KEY;
  if (key.startsWith('sb_secret_')) {
    throw new Error('A Supabase secret key cannot be embedded in a browser build.');
  }
  if (key.startsWith('eyJ')) {
    try {
      const payload = JSON.parse(Buffer.from(key.split('.')[1], 'base64url').toString('utf8'));
      if (payload.role !== 'anon') throw new Error('non-public JWT role');
    } catch {
      throw new Error('Production Admin builds accept only an anon or publishable Supabase key.');
    }
  } else if (!key.startsWith('sb_publishable_')) {
    throw new Error('Production Admin builds accept only an anon or publishable Supabase key.');
  }
}

export default defineConfig(({ mode, isPreview }) => {
  const env = loadEnv(mode, process.cwd(), 'VITE_');
  if (env.VITE_APP_ENV === 'production' && !isPreview) {
    validateProductionEnvironment(env);
  } else if (!isPreview) {
    const key = env.VITE_SUPABASE_ANON_KEY || '';
    if (key.startsWith('sb_secret_')) {
      throw new Error('A Supabase secret key cannot be embedded in a browser build.');
    }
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
