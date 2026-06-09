#!/bin/sh
# usage: issue-yealink.sh <ca.key> <ca.crt> <mac> <model>
set -eu
umask 077

[ $# -eq 4 ] || { echo "usage: ${0##*/} <ca.key> <ca.crt> <mac> <model>" >&2; exit 1; }

ca_key=$1
ca_crt=$2
mac=$(printf '%s' "$3" | tr -d ':-' | tr 'A-F' 'a-f')
model=$(printf '%s' "$4" | tr 'a-z' 'A-Z')

h='[0-9a-f]'
case $mac in
    ($h$h$h$h$h$h$h$h$h$h$h$h) : ;;
    (*) echo "not a valid MAC: $3" >&2; exit 1 ;;
esac

# models this PKI is willing to attest to
case $model in
    (T46S|T53|T53W) : ;;
    (*) echo "unknown model: $4 (known: T46S T53 T53W)" >&2; exit 1 ;;
esac

out=phones/$mac
mkdir -p "$out"

openssl genrsa -out "$out/$mac.key" 2048

openssl req -new -key "$out/$mac.key" \
    -subj "/O=TrixPhone/OU=$model/CN=$mac" -out "$out/$mac.csr"

openssl x509 -req -in "$out/$mac.csr" \
    -CA "$ca_crt" -CAkey "$ca_key" -CAcreateserial \
    -sha256 -days 3650 -extfile device_cert_extensions.cnf \
    -out "$out/$mac.crt"

rm -f "$out/$mac.csr"

# Yealink: cert first, then unencrypted key, one file
cat "$out/$mac.crt" "$out/$mac.key" > "$out/$mac.pem"

openssl verify -CAfile "$ca_crt" "$out/$mac.crt"
