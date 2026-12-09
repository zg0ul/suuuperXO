FROM nginx:stable-alpine

RUN rm -rf /usr/share/nginx/html/*
COPY index.html robots.txt sitemap.xml /usr/share/nginx/html/
COPY assets/ /usr/share/nginx/html/assets/
COPY privacy/index.html /usr/share/nginx/html/privacy/index.html
COPY delete-account/index.html /usr/share/nginx/html/delete-account/index.html

EXPOSE 80
