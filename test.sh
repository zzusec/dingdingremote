sw_vers -productVersion
clang -o post post.c -framework ApplicationServices || exit 1
D="$PWD"; PY="$(command -v python3)"
osa() { perl -e 'alarm 20; exec @ARGV' osascript -e "$1" 2>&1; }
echo "== open two windows"
W1=$(osa "tell application \"Terminal\"
set t to do script \"cd $D; $PY raw.py one.log\"
delay 2
return id of front window
end tell"); echo "w1=$W1"
W2=$(osa "tell application \"Terminal\"
set t to do script \"cd $D; $PY raw.py two.log\"
delay 2
return id of front window
end tell"); echo "w2=$W2"
sleep 3; P=$(pgrep -x Terminal); echo "pid=$P"; ./post $P trusted
mark() { echo "-- $1" | tee -a one.log >> two.log; echo "-- $1"; }
front() { osa 'tell application "System Events" to get name of first process whose frontmost is true'; }
mark "do script abc -> one"; osa "tell application \"Terminal\" to do script \"abc\" in tab 1 of window id $W1"; sleep 1
mark "do script empty -> one"; osa "tell application \"Terminal\" to do script \"\" in tab 1 of window id $W1"; sleep 1
mark "do script chinese -> one"; osa "tell application \"Terminal\" to do script \"中文\" in tab 1 of window id $W1"; sleep 1
mark "do script up arrow -> one"; osa "tell application \"Terminal\" to do script ((ASCII character 27) & \"[A\") in tab 1 of window id $W1"; sleep 1
mark "do script return char -> one"; osa "tell application \"Terminal\" to do script (return) in tab 1 of window id $W1"; sleep 1
mark "post, Terminal in background"; osa 'tell application "Finder" to activate'; sleep 1; front; ./post $P text "bg"; sleep 1
mark "post, window one raised, Terminal in background"; osa "tell application \"Terminal\" to set index of window id $W1 to 1"; sleep 1; front; ./post $P text "raised"; ./post $P key 36; sleep 1
mark "post, Terminal active, window one first"; osa "tell application \"Terminal\"
set selected of tab 1 of window id $W1 to true
set index of window id $W1 to 1
activate
end tell"; sleep 1; front; ./post $P text "a"; ./post $P text "中文😀"; ./post $P key 36; ./post $P key 126; ./post $P key 53; ./post $P key 48; ./post $P key 51; ./post $P key 8 0x40000; ./post $P key 48 0x20000; sleep 1
mark "fast text, 40 keys"; for i in $(seq 40); do ./post $P text "$((i%10))"; done; sleep 1
mark "window two first"; osa "tell application \"Terminal\" to set index of window id $W2 to 1"; ./post $P text "now"; sleep 1; ./post $P text "later"; sleep 1
echo "== one"; cat one.log; echo "== two"; cat two.log
echo "== contents"; osa "tell application \"Terminal\" to return contents of tab 1 of window id $W1" | tail -8
echo "== size"; osa "tell application \"Terminal\" to return {number of rows, number of columns, busy, processes} of tab 1 of window id $W1"
echo "== cursor"; cat > ax.swift <<'S'
import ApplicationServices
let app = AXUIElementCreateApplication(pid_t(CommandLine.arguments[1])!)
func get(_ e: AXUIElement, _ a: String) -> AnyObject? { var v: AnyObject?; return AXUIElementCopyAttributeValue(e, a as CFString, &v) == .success ? v : nil }
if let f = get(app, "AXFocusedUIElement") { let e = f as! AXUIElement
  print(get(e, "AXRole") as Any, get(e, "AXSelectedTextRange") as Any, (get(e, "AXValue") as? String)?.count as Any, get(e, "AXInsertionPointLineNumber") as Any, get(e, "AXVisibleCharacterRange") as Any) } else { print("no focus") }
S
perl -e 'alarm 90; exec @ARGV' swift ax.swift $P
screencapture -x screen.png
time osa "tell application \"Terminal\" to return contents of tab 1 of window id $W1" > /dev/null
