import js from "@eslint/js"
import globals from "globals"
import tseslint from "typescript-eslint"
import { defineConfig, globalIgnores } from "eslint/config"

/** ADR 0012 (SEC-E5-02): only `alert-feed-http.ts` may make HTTP requests in the Stack posts module. */
const ADR_0012 = "ADR 0012: only src/stack-posts/alert-feed-http.ts may make HTTP requests in the Stack posts module."
const HTTP_MODULES = ["undici", "node:http", "node:https", "http", "https", "node:http2", "http2", "node:net", "net", "node:tls", "tls", "axios", "got", "node-fetch"]

export default defineConfig([
  globalIgnores(["dist"]),
  {
    files: ["**/*.ts"],
    extends: [js.configs.recommended, tseslint.configs.recommended],
    languageOptions: { ecmaVersion: 2022, globals: globals.node },
  },
  {
    files: ["src/stack-posts/**/*.ts"],
    ignores: ["src/stack-posts/alert-feed-http.ts", "src/stack-posts/**/*.spec.ts"],
    rules: {
      "no-restricted-globals": ["error", { name: "fetch", message: ADR_0012 }, { name: "XMLHttpRequest", message: ADR_0012 }, { name: "WebSocket", message: ADR_0012 }],
      "no-restricted-properties": ["error", { object: "globalThis", property: "fetch", message: ADR_0012 }, { object: "global", property: "fetch", message: ADR_0012 }],
      "no-restricted-imports": ["error", { paths: HTTP_MODULES.map((name) => ({ name, message: ADR_0012 })) }],
    },
  },
])
