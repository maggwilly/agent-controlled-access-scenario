#!/usr/bin/env bash
# Local run of the two projects of scenario 2, without the gateway: it shows what the tool
# server and the simulated customer system do, not the rights per tool, which the gateway holds.
# The key of the simulated system is made for this run, kept in memory, and never printed.
set -u
here="$(cd "$(dirname "$0")" && pwd)"
out="${1:-$here/.run}"
mkdir -p "$out"

export SIM_API_KEY="$(openssl rand -hex 16)"
export CUSTOMERS_API_KEY="$SIM_API_KEY"
export CUSTOMERS_API_URL=http://localhost:8090
init='{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-03-26","capabilities":{},"clientInfo":{"name":"journey","version":"1"}}}'

jar() { echo "$here/projects/$1/target/quarkus-app/quarkus-run.jar"; }

ready() {
  for _ in $(seq 1 60); do
    curl -sf -o /dev/null "http://localhost:$1/observe/health/ready" && return
    sleep 1
  done
  echo "port $1 not ready"
}

start_tools() {
  QUARKUS_MANAGEMENT_PORT=9882 java -jar "$(jar customer-desk-tools)" >> "$out/tools.log" 2>&1 &
  tools=$!
  ready 9882
}

mcp() {
  curl -s -w '\n[%{http_code}]\n' ${SID:+-H "Mcp-Session-Id: $SID"} \
    -H 'Content-Type: application/json' -H 'Accept: application/json, text/event-stream' \
    -d "$1" http://localhost:8080/mcp | grep -vE '^(event:|$)' | sed 's/^data: //' | cut -c1-4000
}

open_session() {
  SID=$(curl -s -D - -o /dev/null -H 'Content-Type: application/json' \
    -H 'Accept: application/json, text/event-stream' -d "$init" http://localhost:8080/mcp |
    tr -d '\r' | awk -F': ' 'tolower($1)=="mcp-session-id"{print $2}')
  [ -n "$SID" ] && echo "session opened" || echo "no session"
  mcp '{"jsonrpc":"2.0","method":"notifications/initialized"}' > /dev/null
}

call() {
  echo "> $1"
  mcp "{\"jsonrpc\":\"2.0\",\"id\":3,\"method\":\"tools/call\",\"params\":{$1}}"
}

sim_received() { grep -oE '"message":"sim[^"]*"' "$out/sim.log" | sort | uniq -c; }
sim_count() { grep -c '"message":"sim' "$out/sim.log"; }

: > "$out/tools.log"
QUARKUS_HTTP_PORT=8090 QUARKUS_MANAGEMENT_PORT=9881 java -jar "$(jar customer-system-sim)" > "$out/sim.log" 2>&1 &
sim=$!
tools=
trap 'kill $sim $tools 2>/dev/null' EXIT
ready 9881
start_tools

echo "== The simulated customer system, called directly"
curl -s -w ' [%{http_code}]\n' http://localhost:8090/users/1
curl -s -w ' [%{http_code}]\n' -H "X-Api-Key: $SIM_API_KEY" http://localhost:8090/users/1

echo "== The tool server"
SID=
open_session
echo "> tools/list"
mcp '{"jsonrpc":"2.0","id":2,"method":"tools/list"}' | grep -oE '"name":"[a-z_]+"|^\[[0-9]+\]'
call '"name":"get_customer","arguments":{"customerId":1}'
call '"name":"get_customer","arguments":{"customerId":9}'
call '"name":"list_customer_tasks","arguments":{"customerId":1}'
call '"name":"list_customer_tasks","arguments":{"customerId":1,"includeDone":true}'
call '"name":"list_customer_tasks","arguments":{"customerId":9}'
call '"name":"create_customer_task","arguments":{"customerId":2,"title":"Check the \"blue\" order"}'
call '"name":"create_customer_task","arguments":{"customerId":9,"title":"No such customer"}'

echo "== What the simulated system received"
sim_received
before=$(sim_count)

echo "== Arguments outside the contract"
call '"name":"get_customer","arguments":{"customerId":"abc"}'
call '"name":"get_customer","arguments":{"customerId":"1/../2"}'
call '"name":"get_customer","arguments":{"customerId":-1}'
call '"name":"get_customer","arguments":{}'
call '"name":"create_customer_task","arguments":{"customerId":2}'
echo "calls received by the simulated system meanwhile: $(( $(sim_count) - before ))"

echo "== The tool server holds a wrong key"
kill $tools; wait $tools 2>/dev/null
CUSTOMERS_API_KEY=not-the-key start_tools
SID=
open_session
call '"name":"get_customer","arguments":{"customerId":1}'

echo "== The simulated system is stopped"
kill $sim; wait $sim 2>/dev/null
call '"name":"get_customer","arguments":{"customerId":1}'

echo "== Events in the log of the tool server"
grep -oE 'customer-system[.](failed|unreachable)[^}]*' "$out/tools.log" | tr -d '\\\\"' | sort | uniq -c
