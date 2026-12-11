FROM nginx:stable-alpine

RUN rm -rf /usr/share/nginx/html/*
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY index.html robots.txt sitemap.xml app-ads.txt /usr/share/nginx/html/
COPY assets/ /usr/share/nginx/html/assets/
COPY privacy/index.html /usr/share/nginx/html/privacy/index.html
COPY delete-account/index.html /usr/share/nginx/html/delete-account/index.html
COPY join/index.html /usr/share/nginx/html/join/index.html
COPY .well-known/ /usr/share/nginx/html/.well-known/

EXPOSE 80
