# Stage 1: Dependencies इन्स्टॉल करण्यासाठी
FROM node:20-alpine AS builder
WORKDIR /usr/src/app
COPY package*.json ./
RUN npm install --omit=dev

# Stage 2: लहान आणि सुरक्षित Production Image
FROM node:20-alpine
WORKDIR /usr/src/app

# Security: Non-root user वापरा
ENV NODE_ENV=production
COPY --from=builder /usr/src/app/node_modules ./node_modules
COPY package*.json ./
COPY src ./src

RUN chown -R node:node /usr/src/app
USER node

EXPOSE 3000

# Container Health Check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD wget --no-verbose --tries=1 --spider http://localhost:3000/health || exit 1

CMD ["node", "src/server.js"]