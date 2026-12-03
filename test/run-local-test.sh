#!/bin/bash
# Local test against Azurite over TLS. Needs: node, openssl, sudo, an /etc/hosts entry
# "127.0.0.1 devstoreaccount1.blob.azurite.test", Azurite started as in README.md.
set -euo pipefail
cd "$(dirname "$0")"
. ./env.sh
NODE_EXTRA_CA_CERTS=$SSL_CERT_FILE node blob.js create
sudo rm -rf src && sudo ./make-fake-sas-backup.sh "$PWD/src" 20261129-010003F
sudo bash -c ". ./env.sh; SOURCE_ROOT=$PWD/src ../k8s/scripts/backup.sh"
sudo ./make-fake-sas-backup.sh "$PWD/src" 20261130-010002F
sudo bash -c ". ./env.sh; SOURCE_ROOT=$PWD/src ../k8s/scripts/backup.sh"
(cd src && sudo find . -path ./common/20261129-010003F -prune -o -path ./cas/20261129-010003F -prune -o -type f -print0 | sudo xargs -0 sha256sum | sort -k2) > before.sha
sudo rm -rf src && sudo mkdir -p src/common src/cas src/userdata
sudo bash -c ". ./env.sh; RESTORE_USER_DATA=true SOURCE_ROOT=$PWD/src ../k8s/scripts/restore-from-blob.sh 20261130-010002F"
(cd src && sudo find . -type f -print0 | sudo xargs -0 sha256sum | sort -k2) > after.sha
diff before.sha after.sha && echo "restore matches"
NODE_EXTRA_CA_CERTS=$SSL_CERT_FILE node blob.js tiers
