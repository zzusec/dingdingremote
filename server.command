#!/bin/bash
# Runs inside Terminal, which may control itself without asking.
cd "$(dirname "$0")"; touch q/up
while [ ! -f q/stop ]; do
  for f in q/*.ask; do [ -f "$f" ] || continue; osascript "$f" > "${f%.ask}.tmp" 2>&1; rm "$f"; mv "${f%.ask}.tmp" "${f%.ask}.out"; done
  for f in q/*.cmd; do [ -f "$f" ] || continue; bash "$f" > "${f%.cmd}.tmp" 2>&1 & wait $!; rm "$f"; mv "${f%.cmd}.tmp" "${f%.cmd}.out"; done
  sleep 0.05
done
