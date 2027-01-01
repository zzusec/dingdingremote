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
echo "== shell, in the background"; ./bridge $P $W1 120 30 $G sh.out 500 "echo hello %e4%b8%ad%e6%96%87 %f0%9f%98%80" "%0d" "echo abX" "%7f" "%0d" "sleep 20%0d" "%03" "%1b[A%1b[A%0d" "seq 120%0d" "printf 'a\tb\n'%0d" "echo one two" "%1b[D%1b[D" "ZZ" "%0d"; seen $W1 sh; front
echo "== vim"; ./bridge $P $W2 120 30 $G vim.out 700 "vim -u NONE -N t.txt%0d" "ihello %e4%bd%a0%e5%a5%bd%0dline two" "%1b" "yy5p" "gg" "A end%1b" ":set nu%0d"; seen $W2 vim
./bridge $P $W2 120 30 $G vimq.out 700 ":wq%0d" "cat t.txt%0d"; seen $W2 vimq; cat t.txt
echo "== pinyin on"; ./term source com.apple.inputmethod.SCIM.ITABC; ./bridge $P $W1 120 30 $G py.out 500 "ls -d /usr%0d" "echo %e4%b8%ad%0d" "%03"; seen $W1 py; ./term source com.apple.keylayout.ABC
echo "== smaller and larger screens"; ./bridge $P $W1 60 20 $G small.out 300; ./bridge $P $W1 150 45 $G large.out 300; seen $W1 large
echo "== long history"; W3=$(open_sh "seq 60000"); sleep 3; ./bridge $P $W3 120 30 $G long.out 600 "echo end%0d" "seq 300%0d"; seen $W3 long
echo "== minimised"; osa "tell application \"Terminal\" to set miniaturized of window id $W1 to true"; sleep 1; ./bridge $P $W1 120 30 $G mini.out 1000 "echo mini%0d"; seen $W1 mini
echo "== tabs"; ./term raise $P $W2; osa 'tell application "Terminal" to activate'; sleep 1; ./post $P key 17 0x100000; sleep 2
osa 'tell application "Terminal" to get {id, name, count of tabs} of windows'; osa 'tell application "Terminal" to get {tty, selected} of tabs of windows'; ./term list $P
I=$(osa 'tell application "Terminal" to get id of windows' | tr -d ' ' | tr ',' '\n'); for w in $I; do echo "window $w"; ./bridge $P $w 120 30 $G tab$w.out 400 "echo in $w%0d" | head -3; done; osa 'tell application "Terminal" to get {id, selected of tabs} of windows'
screencapture -x screen.png; touch q/stop
