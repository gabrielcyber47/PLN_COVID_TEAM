import type { Config } from "tailwindcss";

const config: Config = {
  darkMode: "class",
  content: [
    "./src/pages/**/*.{js,ts,jsx,tsx,mdx}",
    "./src/components/**/*.{js,ts,jsx,tsx,mdx}",
    "./src/app/**/*.{js,ts,jsx,tsx,mdx}",
  ],
  theme: {
    extend: {
      colors: {
        navy: {
          900: "#0E0E36",
          800: "#111147",
          700: "#1a1a5e",
        },
        tech: {
          600: "#EF7F1A",
          500: "#FB7A2C",
          400: "#FB7A2C",
        },
        accent: {
          red: "#CB3005",
        },
      },
    },
  },
  plugins: [],
};

export default config;
