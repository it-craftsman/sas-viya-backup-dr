#!/bin/sh
# Creates a local CA and a TLS certificate for Azurite.
# Run from anywhere: the files land in this directory, and ca.crt is
# also copied to test/k8s-e2e/ca.crt for the k3s overlay.
# Private keys stay in this directory and are gitignored.
set -eu
DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
cd "$DIR"
openssl req -x509 -newkey rsa:2048 -days 3650 -nodes \
  -keyout ca.key -out ca.crt -subj "/CN=viya-backup-test-ca"
openssl req -newkey rsa:2048 -nodes \
  -keyout tls.key -out tls.csr -subj "/CN=azurite.test"
openssl x509 -req -in tls.csr -CA ca.crt -CAkey ca.key -CAcreateserial \
  -out tls.crt -days 3650 -extfile san.ext
cp ca.crt "$DIR/../k8s-e2e/ca.crt"
echo "wrote $DIR/ca.crt, tls.crt and keys, and $DIR/../k8s-e2e/ca.crt"
