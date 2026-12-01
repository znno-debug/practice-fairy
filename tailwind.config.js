// 레슨요정 Tailwind 설정 — 예전 index.html / share.html 안의 tailwind.config를 옮긴 것.
// HTML에서 클래스를 바꾸거나 추가했으면 `npm run build:css`로 tailwind.css를 다시 만든다.
/** @type {import('tailwindcss').Config} */
module.exports = {
  content: ['./index.html', './share.html', './privacy.html'],
  theme: {
    extend: {
      fontFamily: {
        sans: ['Pretendard', 'ui-sans-serif', 'system-ui', 'sans-serif'],
      },
      colors: {
        brand: {
          50: '#fdf4f5',
          100: '#fbe8eb',
          500: '#e11d48', // Elegant rose red (음악/예체능에 세련된 컬러)
          600: '#be123c',
          700: '#9f1239',
        },
        accent: {
          500: '#6366f1', // Indigo for student pass/tech
          600: '#4f46e5',
        },
      },
    },
  },
  plugins: [],
};
