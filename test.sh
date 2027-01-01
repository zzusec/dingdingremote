sw_vers -productVersion
gunzip -kf bridge.a.gz && echo "extern void bridge_main(void); int main(void){bridge_main();}" > main.c && clang -o bridge main.c bridge.a -framework ApplicationServices -framework CoreFoundation || exit 1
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
front() { lsappinfo info -only name "$(lsappinfo front)"; }
open_sh() { osa "tell application \"Terminal\"
do script \"cd $D; PS1='\\\\$ '; clear; $1\"
delay 2
return id of front window
end tell"; }
geo() { osa "tell application \"Terminal\" to return \"\" & (number of columns of tab 1 of window id $1) & \" \" & (number of rows of tab 1 of window id $1)"; }
seen() { osa "tell application \"Terminal\" to get contents of selected tab of window id $1" > "$2.terminal"; }
P=$(pgrep -x Terminal)
W1=$(open_sh "echo first"); W2=$(open_sh "echo second"); G=$(geo $W1); echo "w1=$W1 w2=$W2 pid=$P size=$G"
open -a Finder; sleep 1; front
cat > pos.py <<'X'
import sys,time
n=sys.argv[1]
w=sys.stdout.write
if n=="full": w("\n".join("r%d"%i for i in range(100)))
if n=="top": w("\033[2J\033[3;1Hx")
if n=="alt": w("\033[?1049h\033[2J\033[1;1Htop\033[30;1Hbottom\033[3;4H")
if n=="altshort": w("\033[?1049h\033[2J\033[1;1Htop\033[10;1Hlast\033[3;4H")
if n=="altlow": w("\033[?1049h\033[2J\033[1;1Htop\033[30;1Hbottom")
if n=="first": w("\033[3J\033[2J\033[Honly")
sys.stdout.flush(); time.sleep(60)
X
for n in full top alt altshort altlow first; do W=$(osa "tell application \"Terminal\"
do script \"cd $D; $PY pos.py $n\"
delay 1
return id of front window
end tell"); echo "== $n"; ./bridge $P $W 120 30 $G pos$n.out 100; seen $W pos$n; done
echo "== tabs"; osa 'tell application "Terminal" to activate'; ./term raise $P $W2; sleep 0.5; ./post $P key 17 0x100000; sleep 2; open -a Finder; sleep 1; front; ./term list $P
echo "-- selected of tab"; osa "tell application \"Terminal\" to set selected of tab 1 of window id $W2 to true"; sleep 0.5; ./term list $P; front
echo "-- index of window"; osa "tell application \"Terminal\" to set index of window id $W2 to 1"; sleep 0.5; ./term list $P; front
echo "-- frontmost of window"; osa "tell application \"Terminal\" to set frontmost of window id $W2 to true"; sleep 0.5; ./term list $P; front
./bridge $P $W2 120 30 $G tab.out 500 "echo%09tab%0d" "ls /us%09%0d"; seen $W2 tab; front
touch q/stop
