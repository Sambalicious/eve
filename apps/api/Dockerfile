# One image, two processes (ADR 0004). Build from the repository root:
#   docker build -f apps/api/Dockerfile .
# Run with command ["node", "dist/main.api.js"] or ["node", "dist/main.worker.js"].
FROM node:22-bookworm-slim AS base
RUN npm install --global pnpm@10.14.0
WORKDIR /repo

FROM base AS build
COPY pnpm-lock.yaml pnpm-workspace.yaml package.json ./
COPY packages/contracts/package.json packages/contracts/
COPY apps/api/package.json apps/api/
RUN pnpm install --frozen-lockfile --filter @job-assistant/api... --ignore-scripts
COPY packages/contracts packages/contracts
COPY apps/api apps/api
RUN pnpm --filter @job-assistant/contracts build \
 && pnpm --filter @job-assistant/api build \
 && pnpm --filter @job-assistant/api deploy --legacy --prod /out

FROM node:22-bookworm-slim AS runtime
ENV NODE_ENV=production
WORKDIR /app
COPY --from=build --chown=node:node /out/node_modules ./node_modules
COPY --from=build --chown=node:node /out/package.json ./package.json
COPY --from=build --chown=node:node /repo/apps/api/dist ./dist
USER node
EXPOSE 3000
CMD ["node", "dist/main.api.js"]
