#!/bin/sh
# Runs inside hqzing/dockerharmony:main.  The artifact directory is mounted at
# /art, and smoke.js at /smoke.js.
set -e

: "${VERSION:?VERSION is required}"
: "${ARCH:?ARCH is required}"
: "${EXPECTED_ARCH:?EXPECTED_ARCH is required}"

# The minimal rootfs does not ship /etc/ssl/openssl.cnf.  Node 26.1's test
# runner tries to read it, so provide an empty default.
mkdir -p /etc/ssl
[ -f /etc/ssl/openssl.cnf ] || : > /etc/ssl/openssl.cnf

rm -rf /tmp/node
mkdir -p /tmp/node
tar -zxf "/art/node-$VERSION-openharmony-$ARCH.tar.gz" -C /tmp/node --strip-components=1
export PATH=/tmp/node/bin:$PATH

node -v
node -e "console.log(process.platform, process.arch)"
node /smoke.js
npm -v

printf "const test=require('node:test');test('ok',()=>{});" > /tmp/t.test.js
node --test /tmp/t.test.js
