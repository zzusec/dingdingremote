sw_vers -productVersion
clang -o post post.c -framework ApplicationServices || exit 1
clang -o post3 post3.c -framework ApplicationServices || exit 1
swiftc -o tail tail.swift 2>&1 | grep error:
clang -o term term.c -framework ApplicationServices -framework Carbon || exit 1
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
./term raise $P $W1
k() { echo "  $*" >> one.log; "$@"; sleep 0.25; }
mark "sequences in one event"
k ./post3 $P "%1b[H"; k ./post3 $P "%1b[5~"; k ./post3 $P "%1bOA"; k ./post3 $P "a%0ab"; k ./post3 $P "a%0db"; k ./post3 $P "%1b[200~x%0dy%1b[201~"; k ./post3 $P "%03"; k ./post3 $P "%0a"; k ./post3 $P "%09"
mark "keys"
k ./post $P key 115 0x20000; k ./post $P key 119 0x20000; k ./post $P key 116 0x20000; k ./post $P key 121 0x20000; k ./post $P key 38 0x40000; k ./post $P key 115 0x820000
for x in "0 a" "11 b" "2 d" "14 e" "3 f" "5 g" "4 h" "34 i" "40 k" "37 l" "46 m" "45 n" "31 o" "35 p" "12 q" "15 r" "1 s" "17 t" "32 u" "9 v" "13 w" "7 x" "16 y" "6 z" "33 [" "42 back" "30 ]" "22 6" "27 -" "49 space"; do set -- $x; echo "  ctrl $2" >> one.log; ./post $P key $1 0x40000; sleep 0.15; done
mark "pinyin on and Terminal active"
osa 'tell application "Terminal" to activate'; sleep 1; ./term raise $P $W1; ./term source com.apple.inputmethod.SCIM.ITABC; sleep 1
k ./post $P text "a"; k ./post $P text "b"; k ./post $P text "ls"; k ./post $P text "中"; k ./post $P key 36; k ./post3 $P "%1b[A"; k ./post3 $P "z"
screencapture -x pinyin.png; ./term source com.apple.keylayout.ABC; sleep 0.5
mark "fast, one process per key without waiting"; for c in a b c d e f g h i j k l m n o p; do ./post3 $P $c; done; sleep 1
echo "== one"; cat one.log
echo "== a second tab"; osa "tell application \"Terminal\" to set index of window id $W2 to 1"; osa 'tell application "System Events" to get name of first process' | head -c 100; ./post $P key 17 0x100000; sleep 2
osa 'tell application "Terminal" to get {id, name, count of tabs} of windows'; ./term list $P; ./term raise $P $W2; sleep 0.5; ./term list $P
osa "tell application \"Terminal\" to get {tty, selected} of tabs of window id $W2"; osa "tell application \"Terminal\" to set selected of tab 1 of window id $W2 to true"; sleep 1; ./term list $P
osa "tell application \"Terminal\" to do script \"cd $D; seq 100000\""; sleep 6; echo "== long history"; ./tail $P
touch q/stop
