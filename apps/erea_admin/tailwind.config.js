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
          yellow: '#FFCC00',
          yellowHover: '#E6B800',
          yellowLight: '#FFF6D1',
          dark: '#0F0F11',
          surface: '#1A1A1E',
          card: '#222226',
          border: '#2E2E34',
        }
      },
      fontFamily: {
        sans: ['Inter', 'system-ui', 'sans-serif'],
        display: ['Montserrat', 'Inter', 'system-ui', 'sans-serif'],
      }
    },
  },
  plugins: [],
}
