#!/bin/sh
# Copyright 2022 The OWASP Coraza contributors
# SPDX-License-Identifier: Apache-2.0

cd /workspace

# Copied from https://github.com/jcchavezs/modsecurity-wasm-filter-e2e/blob/master/tests.sh

step=1
total_steps=1
max_retries=15 #seconds for the server reachability timeout
host=${1:-envoy}
health_url="http://${host}:80"

# Testing if the server is up
echo "[$step/$total_steps] Testing application reachability"
status_code="000"
while [ "$status_code" = "000" ]; do
  status_code=$(curl --write-out "%{http_code}" --silent --output /dev/null $health_url)
  sleep 1
  printf '[Wait] Waiting for response from %s. Timeout: %ds   \r' "$health_url" "$max_retries"
  max_retries=$((max_retries - 1))
  if [ "$max_retries" -eq 0 ]; then
    echo "[Fail] Timeout waiting for response from $health_url, make sure the server is running."
    echo "Envoy Logs:" && cat /home/envoy/logs/envoy.log
    exit 1
  fi
done
if [ "$status_code" -ne 200 ]; then
  printf '\n[Fail] Unexpected status code %s, expected 200. Exiting.\n' "$status_code"
  exit 1
fi
printf '\n[Ok] Got status code %s, expected 200. Ready to start.\n' "$status_code"


FTW_CLOUDMODE=${FTW_CLOUDMODE:-false}

if [ -z "${FTW_INCLUDE}" ]; then
  FTW_INCLUDE=""
else
  FTW_INCLUDE="-i ${FTW_INCLUDE}"
fi

/ftw run -d coreruleset/tests/regression/tests --config ftw.yml --read-timeout=10s --cloud=$FTW_CLOUDMODE $FTW_INCLUDE || exit 1
