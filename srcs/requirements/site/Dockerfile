FROM alpine:3.23

RUN apk add --no-cache busybox-extras

COPY ./files /var/www/html/

EXPOSE 8080

CMD [ "httpd", "-u", "nobody", "-f", "-p", "8080", "-h", "/var/www/html" ]
