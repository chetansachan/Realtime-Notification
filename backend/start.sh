#!/bin/sh
# Container entrypoint for the free-tier single-service deployment.
#
# Free Render instances allow one web service and no background workers, so the
# API and the BullMQ worker share this container. Migrations run first, before
# either process opens a connection pool to a schema that may not exist yet.
set -e

echo "running migrations"
node node_modules/.bin/node-pg-migrate up -m migrations

echo "starting worker"
node dist/src/worker.js &
worker_pid=$!

# If the worker dies, take the container down with it so Render restarts both
# processes instead of serving API traffic with a silently dead work queue.
trap 'kill "$worker_pid" 2>/dev/null || true' INT TERM

echo "starting api"
node dist/src/server.js &
api_pid=$!

wait "$api_pid"
status=$?
kill "$worker_pid" 2>/dev/null || true
exit "$status"
