import ApplicationServices
let app = AXUIElementCreateApplication(pid_t(CommandLine.arguments[1])!)
func get(_ e: AXUIElement, _ a: String) -> AnyObject? { var v: AnyObject?; return AXUIElementCopyAttributeValue(e, a as CFString, &v) == .success ? v : nil }
if let f = get(app, "AXFocusedUIElement") { let e = f as! AXUIElement
  print(get(e, "AXRole") as Any, get(e, "AXSelectedTextRange") as Any, (get(e, "AXValue") as? String)?.count as Any, get(e, "AXInsertionPointLineNumber") as Any, get(e, "AXVisibleCharacterRange") as Any) } else { print("no focus") }
