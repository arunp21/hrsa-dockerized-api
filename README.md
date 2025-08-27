# Dockerizing a NodeJS API

## Step 0: Initialization

A web api is a prerequisite. To build a web api with typescript, first run:

```bash
npm init -y
npm i dotenv express
npm i --save-dev @types/node tsx typescript
```

This command initializes a package.json and installs:

- dotenv - for reading `.env` files
- express - for our web server
- typescript - for type-safe javascript
- tsx - for executing typescript in development enviornment

Typescript needs a tsconfig.json. A good starting point would be:

```json
{
  // Visit https://aka.ms/tsconfig to read more about this file
  "compilerOptions": {
    "module": "nodenext",
    "target": "esnext",
    "types": [],
    "esModuleInterop": true,
    "forceConsistentCasingInFileNames": true,
    "sourceMap": true,
    "declaration": true,
    "declarationMap": true,
    "noUncheckedIndexedAccess": true,
    "exactOptionalPropertyTypes": true,
    "strict": true,
    "verbatimModuleSyntax": true,
    "isolatedModules": true,
    "noUncheckedSideEffectImports": true,
    "moduleDetection": "force",
    "skipLibCheck": true,
    "outDir": "dist"
  },
  "include": ["src/**/*"],
  "exclude": ["node_modules"]
}
```

After initializing typescript, server can be created at `src/server.ts`:

```typescript
import "dotenv/config";
import express from "express";
const app = express();
const port = process.env.PORT || 3000;

app.get("/", (req, res) => {
  res.send("hello world!");
});

app.listen(port, () => {
  console.log(`Server is running at http://localhost:${port}`);
});
```

The `.env` file can be created right after:

```
PORT=3000
```

This can be ran through the command `npx tsx src/server.ts` and built with tsc (`npx tsc`).
It is best practice to make commands (such as `npx tsx` and `npx tsc`) scripts in the package.json, and it is done like this:

```json
{
  // ...
  "scripts": {
    "dev": "tsx watch src/server.ts",
    "build": "tsc"
  }
  // ...
}
```

## Step 1: Dockerfile

Docker has images for many runtimes, including NodeJS. If a specific runtime doesn't have a docker image, a custom one can be built from a base image (such as alpine linux, debian, etc) and install or build the required dependencies.
One good practice is to never ship local build artifacts to the server, rather to build on the server.
To ignore local build artifacts, we can create a `.dockerignore`:

```
node_modules/
dist/
```

### Building

If the project requires a build step, such as this one, multiple docker stages can be used.
If a build step isn't required, then this section can be skipped.

In `Dockerfile`:

```Dockerfile
# Using official nodejs docker image.
FROM node:20-alpine AS build

WORKDIR /usr/src/app

# Copying all of our packages:

COPY package*.json ./

# Installing packages
RUN npm install

COPY . .

# Building
RUN npm run build
```

### Production

In `Dockerfile` (after the build step, if applicable)

```
# Using official nodejs docker image.
FROM node:20-alpine AS production

# Running as non root user for security
RUN addgroup -S app && adduser -S app -G app
USER app

WORKDIR /usr/src/app

# Copying our packages:

COPY package*.json ./

# Copying our built application
COPY --from=build /usr/src/app/dist ./dist

# OR, if your application doesn't require building:
COPY . ./dist

# Run with the specific command for your runtime, with each command argument as an element in the array:
CMD ["node", "dist/server.js"]
```

Even though the Dockerfile is done, it is best practice to use docker compose as well.

### Docker Compose (dev)

Create a `docker-compose.dev.yml`:

```yml
services:
  api:
    build:
      context: .
      target: build
    volumes:
      # Maps dev project into container
      - ./:/usr/src/app
      # Stops container node_modules from being overwritten
      - /usr/src/app/node_modules
    ports:
      # using PORT from .env file
      - ${PORT}:${PORT}
    command: npm run dev
```

To start this container, run:

```bash
docker compose -f docker-compose.dev.yml up
```

### Docker Compose (production)

Create a `docker-compose.yml`:

```yml
services:
  api:
    build:
      context: .
      target: production
    ports:
      - ${PORT}:${PORT}
```

To start this container, run:

```bash
docker compose up --build
```
