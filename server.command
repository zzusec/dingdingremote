#!/bin/bash
# Runs inside Terminal, which may control itself without asking.
cd "$(dirname "$0")"; touch q/up
while [ ! -f q/stop ]; do
  for f in q/*.ask; do [ -f "$f" ] || continue; osascript "$f" > "${f%.ask}.tmp" 2>&1; rm "$f"; mv "${f%.ask}.tmp" "${f%.ask}.out"; done
  sleep 0.05
done
