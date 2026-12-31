#!/usr/bin/env bash
# Run a command with a tighter Go heap for the Soong analyzer (62 GB host).
export GOMEMLIMIT=30GiB
export GOGC=50
exec "$@"
