sw_vers -productVersion
clang -o post post.c -framework ApplicationServices || exit 1
swiftc -o ax ax.swift 2>&1 | grep error: ; chmod +x raw.py
D="$PWD"; PY="$(command -v python3)"; mkdir -p q; n=0
open -a Terminal "$D/server.command"
for i in $(seq 60); do [ -f q/up ] && break; sleep 0.5; done; [ -f q/up ] || { echo "no server"; screencapture -x screen.png; exit 1; }
osa() { n=$((n + 1)); local f="q/$RANDOM$n"; printf '%s' "$1" > "$f.new"; mv "$f.new" "$f.ask"; for i in $(seq 100); do [ -f "$f.out" ] && { cat "$f.out"; return; }; sleep 0.1; done; echo "TIMEOUT"; }
open_raw() { osa "tell application \"Terminal\"
do script \"cd $D; $PY raw.py $1\"
delay 2
return id of front window
end tell"; }
W1=$(open_raw one.log); W2=$(open_raw two.log); P=$(pgrep -x Terminal); echo "w1=$W1 w2=$W2 pid=$P"; ./post $P trusted
osa 'tell application "Terminal" to get {id, name} of windows'
mark() { echo "-- $1" | tee -a one.log >> two.log; echo "-- $1"; }
front() { lsappinfo info -only name "$(lsappinfo front)"; }
T="tell application \"Terminal\" to do script"; AT="in tab 1 of window id $W1"
mark "do script abc -> one"; osa "$T \"abc\" $AT"; sleep 1
mark "do script empty"; osa "$T \"\" $AT"; sleep 1
mark "do script chinese"; osa "$T \"中文\" $AT"; sleep 1
mark "do script escape [A"; osa "$T ((ASCII character 27) & \"[A\") $AT"; sleep 1
mark "do script return"; osa "$T return $AT"; sleep 1
mark "post, Terminal in background, one raised"; osa "tell application \"Terminal\" to set index of window id $W1 to 1"; open -a Finder; sleep 1; front; ./post $P text "bg"; ./post $P key 36; sleep 1
mark "post, activated, one first"; osa "tell application \"Terminal\"
set selected of tab 1 of window id $W1 to true
set index of window id $W1 to 1
activate
end tell"; sleep 1; front
for k in "text a" "text 中文😀" "key 36" "key 126" "key 53" "key 48" "key 51" "key 8 0x40000" "key 48 0x20000" "key 115" "key 117"; do echo "  $k" >> one.log; ./post $P $k; sleep 0.2; done
mark "fast text, 40 keys"; for i in $(seq 40); do ./post $P text "$((i%10))"; done; sleep 1
mark "long text in one event"; ./post $P text "the quick brown fox jumps over the lazy dog"; sleep 1
mark "two first, at once and a second later"; osa "tell application \"Terminal\" to set index of window id $W2 to 1"; ./post $P text "now"; sleep 1; ./post $P text "later"; sleep 1
echo "== one"; cat one.log; echo "== two"; cat two.log
echo "== contents"; osa "tell application \"Terminal\" to return contents of tab 1 of window id $W1" | tail -6
echo "== size"; osa "tell application \"Terminal\" to return {number of rows, number of columns, busy, processes} of tab 1 of window id $W1"
echo "== ax, Terminal active"; ./ax $P; open -a Finder; sleep 1; echo "== ax, in background"; ./ax $P
osa "tell application \"Terminal\" to do script \"printf '\\\\\\\\033[2J\\\\\\\\033[5;10Hhere'; sleep 100\""; sleep 2; echo "== ax, cursor at row 5 column 14"; ./ax $P
screencapture -x screen.png; touch q/stop
