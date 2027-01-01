import ApplicationServices
@_silgen_name("_AXUIElementGetWindow") func axWindow(_ e: AXUIElement, _ id: UnsafeMutablePointer<UInt32>) -> AXError
let pid = pid_t(CommandLine.arguments[1])!
let app = AXUIElementCreateApplication(pid)
func get(_ e: AXUIElement, _ a: String) -> AnyObject? { var v: AnyObject?; return AXUIElementCopyAttributeValue(e, a as CFString, &v) == .success ? v : nil }
func area(_ e: AXUIElement, _ d: Int) -> AXUIElement? {
  if get(e, "AXRole") as? String == "AXTextArea" { return e }
  if d == 0 { return nil }
  for c in (get(e, "AXChildren") as? [AXUIElement]) ?? [] { if let r = area(c, d - 1) { return r } }
  return nil
}
for w in (get(app, "AXWindows") as? [AXUIElement]) ?? [] {
  var id: UInt32 = 0; _ = axWindow(w, &id)
  let t = Date()
  guard let a = area(w, 6) else { print(id, "no text area"); continue }
  var r = CFRange(); if let v = get(a, "AXSelectedTextRange") { AXValueGetValue(v as! AXValue, .cfRange, &r) }
  let s = (get(a, "AXValue") as? String) ?? ""
  let before = (s as NSString).substring(to: min(r.location, (s as NSString).length))
  print("window", id, "main", get(w, "AXMain") as Any, "chars", s.count, "cursor", r.location, "cursor line", before.components(separatedBy: "\n").count, "of", s.components(separatedBy: "\n").count, "col", before.components(separatedBy: "\n").last!.count, "ms", Int(Date().timeIntervalSince(t) * 1000))
}
