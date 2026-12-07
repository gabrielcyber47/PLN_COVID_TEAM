import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  reactStrictMode: true,
  async rewrites() {
    const backendUrl = process.env.BACKEND_URL?.trim().replace(/\/+$/, "");

    if (!backendUrl) {
      if (process.env.VERCEL) {
        throw new Error("Configure BACKEND_URL nas variaveis da Vercel para encaminhar /api ao backend.");
      }
      return [];
    }

    let backendOrigin: URL;
    try {
      backendOrigin = new URL(backendUrl);
    } catch {
      throw new Error("BACKEND_URL precisa ser uma URL absoluta, por exemplo https://pln-covid-api.onrender.com.");
    }

    if (!["http:", "https:"].includes(backendOrigin.protocol)) {
      throw new Error("BACKEND_URL precisa usar HTTP ou HTTPS.");
    }

    return [
      {
        source: "/api/:path*",
        destination: `${backendUrl}/api/:path*`,
      },
    ];
  },
};

export default nextConfig;
