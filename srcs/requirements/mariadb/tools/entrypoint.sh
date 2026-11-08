#!/bin/sh

DATADIR="/var/lib/mysql"

if [ ! -d "$DATADIR/mysql" ]; then
	mariadb-install-db --user=mysql --datadir="$DATADIR"
fi

# TODO: creer les tables avec les bons droits
# TODO: ajouter les utilisateurs et les permissions

exec mariadbd --user=mysql
