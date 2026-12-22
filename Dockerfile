FROM nginx:1.31.11-alpine-slim

COPY nginx/project.conf /etc/nginx/conf.d/default.conf
COPY site/index.html /var/www/html/index.html