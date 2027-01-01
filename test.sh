sw_vers -productVersion
clang -o post post.c -framework ApplicationServices || exit 1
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
front
open -a Finder; sleep 1; front; ./term list $P
mark "raise one in the background by accessibility, then type at once"; ./term raise $P $W1; ./post $P text "one1"; sleep 0.5; front
mark "raise two, type at once"; ./term raise $P $W2; ./post $P text "two1"; sleep 0.5; front
mark "minimized"; osa "tell application \"Terminal\" to set miniaturized of window id $W1 to true"; sleep 1; ./term list $P; ./term raise $P $W1; ./post $P text "min"; sleep 1; ./ax $P
osa "tell application \"Terminal\" to set miniaturized of window id $W1 to false"; sleep 1
mark "hidden app"; osa 'tell application "System Events" to get name of first process' >/dev/null; ./term raise $P $W1
mark "pinyin on"; ./term source com.apple.inputmethod.SCIM; ./term source com.apple.inputmethod.SCIM.ITABC; sleep 1
./post $P text "a"; sleep 0.3; ./post $P text "ls -la"; sleep 0.3; ./post $P text "中文"; sleep 0.3; ./post $P key 36; sleep 0.3; ./post $P key 126; ./post $P key 8 0x40000; sleep 1
mark "pinyin on, no-op key code 255"; sed 's/CGKeyCode code = 0/CGKeyCode code = 255/' post.c > post2.c; clang -o post2 post2.c -framework ApplicationServices; ./post2 $P text "b"; sleep 0.3; ./post2 $P text "pwd"; sleep 0.3; ./post2 $P key 36; sleep 1
./term source com.apple.keylayout.ABC; sleep 0.5; ./post $P text "c"; sleep 1
screencapture -x screen.png
echo "== one"; cat one.log; echo "== two"; cat two.log
printf 'printf "\\033[2J\\033[5;10Hhere"; sleep 100\n' > pos.sh
W3=$(osa "tell application \"Terminal\"
do script \"cd $D; bash pos.sh\"
delay 2
return id of front window
end tell"); echo "== cursor at row 5 column 14 in $W3"; ./ax $P
cat > alt.sh <<'X'
seq 60; printf '\033[?1049h\033[2J\033[1;1Htop\033[30;1Hbottom\033[3;4H'; sleep 100
X
W4=$(osa "tell application \"Terminal\"
do script \"cd $D; bash alt.sh\"
delay 2
return id of front window
end tell"); echo "== alternate screen in $W4, cursor row 3 column 4"; ./ax $P
echo 'for i in $(seq 40); do printf "%0200d\n" $i; done; sleep 100' > wrap.sh
W5=$(osa "tell application \"Terminal\"
do script \"cd $D; bash wrap.sh\"
delay 2
return id of front window
end tell"); echo "== wrapped lines in $W5"; ./ax $P
touch q/stop
