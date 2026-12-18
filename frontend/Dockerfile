# Stage 1: Build Angular 18 production bundle
FROM node:20-alpine AS builder
WORKDIR /app

COPY package.json ./
RUN npm install --no-audit --no-fund

COPY angular.json tsconfig.json tsconfig.app.json ./
COPY src ./src
RUN npm run build -- --configuration=production

# Stage 2: Serve static files with lightweight Nginx
FROM nginx:1.27-alpine

# Remove default Nginx static assets and config
RUN rm -rf /usr/share/nginx/html/*

# Angular 18 application builder outputs to dist/<project>/browser
COPY --from=builder /app/dist/food-ui/browser /usr/share/nginx/html
COPY nginx.conf /etc/nginx/conf.d/default.conf

EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
