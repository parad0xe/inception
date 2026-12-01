FROM alpine:3.23

WORKDIR /tmp

RUN apk add --no-cache openssh-server libncursesw \
	&& ssh-keygen -A

RUN apk add --no-cache --virtual .build-deps \
	git make gcc build-base musl-dev ncurses-dev \
	&& git clone https://github.com/parad0xe/ft_shmup.git \
	&& cd ft_shmup \
	&& make \
	&& install -m 755 ./ft_shmup /usr/local/bin/ft_shmup \
	&& cd .. \
	&& rm -rf ft_shmup \
	&& apk del .build-deps

COPY ./conf/sshd_custom.conf /etc/ssh/sshd_config.d/sshd_custom.conf
COPY --from=shared helpers.sh /usr/local/bin/
COPY ./scripts/ /usr/local/bin/

RUN chmod +x \
	/usr/local/bin/entrypoint.sh

EXPOSE 4242

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
