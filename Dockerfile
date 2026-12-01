
# =========================
# Dependencies stage
# =========================
FROM node:22-bookworm-slim AS deps

WORKDIR /app

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
       openssl \
       ca-certificates \
    && rm -rf /var/lib/apt/lists/*

COPY package*.json ./

RUN npm ci

# =========================
# Build stage
# =========================
FROM deps AS builder

COPY . .

# Generate Prisma Client for Debian
RUN npx prisma generate

# Verify generated Prisma engines
RUN node -e "console.log('BUILD PRISMA ENGINES:', require('fs').readdirSync('node_modules/.prisma/client').filter(f => f.includes('query_engine')))"

# Build NestJS
RUN npx nest build

# =========================
# Production stage
# =========================
FROM node:22-bookworm-slim AS runner

WORKDIR /app

ENV NODE_ENV=production

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
       openssl \
       ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Verify operating system and OpenSSL
RUN openssl version && cat /etc/os-release

COPY package*.json ./

# Install production dependencies
RUN npm ci --omit=dev

# Copy Prisma schema and generated client
COPY --from=builder /app/prisma ./prisma
COPY --from=builder /app/node_modules/@prisma ./node_modules/@prisma
COPY --from=builder /app/node_modules/.prisma ./node_modules/.prisma

# Verify Prisma engines in production image
RUN node -e "console.log('RUNNER PRISMA ENGINES:', require('fs').readdirSync('node_modules/.prisma/client').filter(f => f.includes('query_engine')))"

# Copy compiled NestJS application
COPY --from=builder /app/dist ./dist

# Create upload directories
RUN mkdir -p uploads/listings uploads/payment-settings

EXPOSE 3000

CMD ["node", "dist/src/main.js"]
