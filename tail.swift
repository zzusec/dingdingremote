import ApplicationServices
let app = AXUIElementCreateApplication(pid_t(CommandLine.arguments[1])!)
func get(_ e: AXUIElement, _ a: String) -> AnyObject? { var v: AnyObject?; return AXUIElementCopyAttributeValue(e, a as CFString, &v) == .success ? v : nil }
func area(_ e: AXUIElement, _ d: Int) -> AXUIElement? { if get(e, "AXRole") as? String == "AXTextArea" { return e }; if d == 0 { return nil }
  for c in (get(e, "AXChildren") as? [AXUIElement]) ?? [] { if let r = area(c, d - 1) { return r } }; return nil }
let a = area((get(app, "AXMainWindow") ?? get(app, "AXFocusedWindow")) as! AXUIElement, 6)!
var names: CFArray?; AXUIElementCopyParameterizedAttributeNames(a, &names); print(names as Any)
var t = Date(); let all = get(a, "AXValue") as! String; print("whole", (all as NSString).length, "ms", Date().timeIntervalSince(t) * 1000)
t = Date(); let n = get(a, "AXNumberOfCharacters") as? Int ?? -1
var r = CFRange(location: max(0, n - 200), length: min(200, n)); let p = AXValueCreate(.cfRange, &r)!; var out: AnyObject?
let err = AXUIElementCopyParameterizedAttributeValue(a, "AXStringForRange" as CFString, p, &out)
print("count", n, "tail", err.rawValue, (out as? String) == (all as NSString).substring(from: max(0, n - 200)), "ms", Date().timeIntervalSince(t) * 1000)
