import path from "path"
import tailwindcss from "@tailwindcss/vite"
import react from "@vitejs/plugin-react"
import { defineConfig } from "vitest/config"

/**
 * The browser must see the API under /v1 on the dashboard's own origin
 * (api-contract.md, Base URL). In development Vite forwards /v1 to the api
 * process. Set the api's PUBLIC_ORIGIN to this dev server's origin.
 */
const apiProxyTarget = process.env.API_PROXY_TARGET ?? "http://localhost:3000"

// https://vite.dev/config/
export default defineConfig({
  plugins: [react(), tailwindcss()],
  resolve: {
    alias: {
      "@": path.resolve(import.meta.dirname, "./src"),
    },
  },
  define: {
    'import.meta.env.VITE_BASENAME': JSON.stringify(process.env.VITE_BASENAME || ''),
  },
  server: {
    proxy: {
      "/v1": { target: apiProxyTarget, xfwd: true },
    },
  },
  test: {
    environment: "jsdom",
    setupFiles: ["./src/shared/testing/setup.ts"],
    include: ["src/**/*.test.{ts,tsx}"],
    restoreMocks: true,
    // Per-test durations for flakiness reviews (not committed).
    reporters: ["default", ["json", { outputFile: "node_modules/.tmp/test-results.json" }]],
  },
})
