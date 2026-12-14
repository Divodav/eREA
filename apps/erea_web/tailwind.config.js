/** @type {import('tailwindcss').Config} */
export default {
  content: ['./index.html', './src/**/*.{js,ts,jsx,tsx}'],
  theme: {
    extend: {
      colors: {
        erea: {
          yellow: '#FFCC00',
          yellowDeep: '#E6B800',
          yellowSoft: '#FFF6D1',
          ink: '#0F0F11',
          onyx: '#101013',
          coal: '#17171B',
          paper: '#FBFBF8',
          sand: '#F4F2ED',
          line: '#E6E3DC',
          lineDark: '#2A2A31',
          body: '#35353B',
          muted: '#6D6D74',
          mutedDark: '#9C9CA6',
        },
      },
      fontFamily: {
        sans: ['Inter', 'system-ui', 'Segoe UI', 'sans-serif'],
        display: ['Montserrat', 'Inter', 'system-ui', 'sans-serif'],
      },
      maxWidth: {
        shell: '1240px',
        reading: '68ch',
      },
      letterSpacing: {
        tightest: '-0.045em',
        caps: '0.18em',
      },
      borderRadius: {
        '4xl': '2rem',
      },
      boxShadow: {
        ticket: '0 24px 60px -32px rgba(11, 11, 12, 0.45)',
        soft: '0 1px 2px rgba(11, 11, 12, 0.04)',
        lift: '0 18px 44px -28px rgba(11, 11, 12, 0.4)',
      },
      transitionTimingFunction: {
        cubic: 'cubic-bezier(0.16, 1, 0.3, 1)',
      },
      keyframes: {
        'fade-up': {
          from: { opacity: '0', transform: 'translateY(14px)' },
          to: { opacity: '1', transform: 'translateY(0)' },
        },
        'draw-line': {
          from: { transform: 'scaleX(0)' },
          to: { transform: 'scaleX(1)' },
        },
        'pulse-dot': {
          '0%, 100%': { opacity: '1', transform: 'scale(1)' },
          '50%': { opacity: '0.35', transform: 'scale(0.7)' },
        },
        'sheet-up': {
          from: { transform: 'translateY(100%)' },
          to: { transform: 'translateY(0)' },
        },
        'fade-in': {
          from: { opacity: '0' },
          to: { opacity: '1' },
        },
        pop: {
          from: { opacity: '0', transform: 'scale(0.4)' },
          to: { opacity: '1', transform: 'scale(1)' },
        },
        breathe: {
          '0%, 100%': { transform: 'scale(1)' },
          '50%': { transform: 'scale(1.07)' },
        },
      },
      animation: {
        'fade-up': 'fade-up 0.6s cubic-bezier(0.16, 1, 0.3, 1) both',
        'draw-line': 'draw-line 0.8s cubic-bezier(0.16, 1, 0.3, 1) both',
        'pulse-dot': 'pulse-dot 2s ease-in-out infinite',
        'sheet-up': 'sheet-up 0.38s cubic-bezier(0.16, 1, 0.3, 1) both',
        'fade-in': 'fade-in 0.25s ease-out both',
        pop: 'pop 0.5s cubic-bezier(0.34, 1.56, 0.64, 1) both',
        breathe: 'breathe 2s ease-in-out infinite',
      },
    },
  },
  plugins: [],
};
