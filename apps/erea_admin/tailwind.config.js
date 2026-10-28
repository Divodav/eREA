/** @type {import('tailwindcss').Config} */
export default {
  content: [
    "./index.html",
    "./src/**/*.{js,ts,jsx,tsx}",
  ],
  theme: {
    extend: {
      colors: {
        erea: {
          yellow: '#FFC400',
          yellowHover: '#E5B000',
          yellowLight: '#FFFBEA',
          dark: '#111111',
          surface: '#1A1A1A',
          card: '#222222',
          border: '#2E2E2E',
        }
      },
      fontFamily: {
        sans: ['Inter', 'Montserrat', 'system-ui', 'sans-serif'],
      }
    },
  },
  plugins: [],
}
