
# =========================
# Build stage
# =========================
FROM node:22-alpine AS builder

WORKDIR /app

RUN apk add --no-cache openssl

COPY package*.json ./
RUN npm ci

COPY prisma ./prisma
COPY . .

RUN npx prisma generate --schema=./prisma/schema.prisma
RUN npx nest build

# =========================
# Production stage
# =========================
FROM node:22-alpine AS runner

WORKDIR /app

ENV NODE_ENV=production

RUN apk add --no-cache openssl

COPY package*.json ./
RUN npm ci --omit=dev

COPY --from=builder /app/prisma ./prisma

COPY --from=builder /app/node_modules/@prisma ./node_modules/@prisma
COPY --from=builder /app/node_modules/.prisma ./node_modules/.prisma

COPY --from=builder /app/dist ./dist

RUN mkdir -p uploads/listings uploads/payment-settings

EXPOSE 3000

CMD ["node", "dist/src/main.js"]
