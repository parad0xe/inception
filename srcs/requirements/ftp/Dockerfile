FROM alpine:3.23

RUN apk add --no-cache vsftpd

COPY ./conf/vsftpd.conf /etc/vsftpd/vsftpd.conf
COPY --from=shared helpers.sh /usr/local/bin/
COPY ./scripts/ /usr/local/bin/

RUN chmod +x \
	/usr/local/bin/entrypoint.sh

EXPOSE 2000

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
