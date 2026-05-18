import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  output: "standalone", // CRITICAL: Enables ultra-lightweight Docker images
  reactStrictMode: true,
};

export default nextConfig;
