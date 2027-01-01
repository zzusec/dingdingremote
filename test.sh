sw_vers -productVersion
gunzip -kf session.a.gz && echo "extern void session_main(void); int main(void){session_main();}" > main.c && clang -o session main.c session.a -Wl,-undefined,dynamic_lookup $(for f in ApplicationServices CoreFoundation CoreServices AppKit Foundation Security; do echo -framework $f; done) -lobjc -liconv 2>&1 | grep -v warning | head -20; [ -x session ] || exit 1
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
P=$(pgrep -x Terminal); cp raw.py keys.py
cat >> server.log </dev/null
mkdir -p shim; cat > shim/osascript <<'X'
#!/bin/bash
# Has Terminal's own shell run it.
cd "$(dirname "$0")/.."; f="q/s$RANDOM$RANDOM"; { [ "$1" = -e ] && printf '%s' "$2"; } > "$f.new"; mv "$f.new" "$f.ask"
for i in $(seq 100); do [ -f "$f.out" ] && { cat "$f.out"; grep -q "execution error\|syntax error" "$f.out" && exit 1; exit 0; }; sleep 0.02; done; exit 1
X
chmod +x shim/osascript
run() { PATH="$D/shim:$PATH" perl -e 'alarm 60; exec @ARGV' "$@"; }
W1=$(open_sh "echo first"); W2=$(open_sh "echo second"); echo "w1=$W1 w2=$W2 pid=$P"
open -a Finder; sleep 1; front
echo "== shell"; run ./session $W1 120 30 sh.out 400 "echo hello %e4%b8%ad%e6%96%87 %f0%9f%98%80%0d" "printf 'a%5ctb%5cn'%0d" "sleep 20%0d" "%03" "ls /us%09%0d" "seq 120%0d" "echo one two%1b[D%1b[DZZ%0d" "@size 100 40" "echo wide%0d" "@size 120 30" "clear%0d"  "echo cleared%0d"; seen $W1 sh; front
echo "== vim"; run ./session $W2 120 30 vim.out 500 "vim -u NONE -N t.txt%0d" "ihello %e4%bd%a0%e5%a5%bd%0dline two%1b" "yy40p" "gg" "A end%1b" "%06" ":set nu%0d"; seen $W2 vim
run ./session $W2 120 30 vimq.out 500 ":wq%0d" "head -3 t.txt%0d"; seen $W2 vimq; head -2 t.txt
echo "== keys"; W4=$(open_sh "$PY keys.py keys.log"); run ./session $W4 120 30 keys.out 250 "%1b[H" "%1b[F" "%1b[5~" "%1b[6~" "%1b[3~" "%1b[Z" "%01%05%1a%1c" "%1f" "%00" "%7f" "%09" "%1b" "%1bb" "a%0ab" "%1b[1;5C" "%1bOP" "%1b[15~" | grep -v '^Ok'; cat keys.log; cat q/*.err 2>/dev/null
echo "== paste"; for i in $(seq 120); do printf 'line %03d 中文 abcdefghijklmnop%%0d' $i; done > paste.txt
W5=$(open_sh "stty -icanon -echo; cat > pasted.log"); run ./session $W5 120 30 paste.out 3000 "$(cat paste.txt)" "%03"; wc -l pasted.log; diff <(sed 's/%0d/\n/g' paste.txt) pasted.log | head -5 && echo compared
echo "== hidden tab, switched away, closed"; osa 'tell application "Terminal" to activate'; osa "tell application \"Terminal\" to set index of window id $W2 to 1"; sleep 0.5; ./post $P key 17 0x100000; sleep 2; W3=$(osa 'tell application "Terminal" to return id of front window'); open -a Finder; sleep 1
run ./session $W2 120 30 tab.out 700 "echo tab%0d" "@sh osascript -e 'tell application \"Terminal\" to set index of window id $W3 to 1'" "echo again%0d" "exec true%0d" "@sh osascript -e 'tell application \"Terminal\" to close window id $W2'" "@sh sleep 4" "x"; front
touch q/stop
