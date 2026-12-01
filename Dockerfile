
# =========================
# Build stage
# =========================
FROM node:22-alpine AS builder

WORKDIR /app

# Install OpenSSL required by Prisma
RUN apk add --no-cache openssl

# Copy package files
COPY package*.json ./

# Install all dependencies (including dev dependencies)
RUN npm ci

# Copy Prisma schema
COPY prisma ./prisma

# Copy the rest of the project
COPY . .

# Generate Prisma Client from schema
RUN npx prisma generate --schema=./prisma/schema.prisma

# Build NestJS application
RUN npx nest build


# =========================
# Production stage
# =========================
FROM node:22-alpine AS runner

WORKDIR /app

ENV NODE_ENV=production

# Install OpenSSL
RUN apk add --no-cache openssl

# Copy package files
COPY package*.json ./

# Install production dependencies only
RUN npm ci --omit=dev

# Copy Prisma schema
COPY --from=builder /app/prisma ./prisma

# Copy generated Prisma Client
COPY --from=builder /app/node_modules/@prisma/client ./node_modules/@prisma/client
COPY --from=builder /app/node_modules/.prisma ./node_modules/.prisma

# Copy compiled NestJS application
COPY --from=builder /app/dist ./dist

# Create upload directories
RUN mkdir -p uploads/listings uploads/payment-settings

# Expose application port
EXPOSE 3000

# Start application
CMD ["node", "dist/src/main.js"]
