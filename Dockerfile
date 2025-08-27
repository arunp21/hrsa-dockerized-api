# Using official nodejs docker image.
FROM node:20-alpine AS build

WORKDIR /usr/src/app

# Copying package files first for better caching
COPY package*.json ./

# Installing all dependencies (including dev dependencies for building)
RUN npm ci

# Copying source code
COPY . .

# Building the TypeScript application
RUN npm run build

# Production stage
FROM node:20-alpine AS production

# Running as non root user for security
RUN addgroup -S app && adduser -S app -G app

WORKDIR /usr/src/app

# Copying package files
COPY package*.json ./

# Installing only production dependencies
RUN npm ci --only=production && npm cache clean --force

# Copying built application from build stage
COPY --from=build /usr/src/app/dist ./dist

# Switching to non-root user
USER app

# Expose the port (will be overridden by docker-compose)
EXPOSE 3000

# Run the compiled application
CMD ["node", "dist/server.js"]
