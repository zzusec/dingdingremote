// raise <pid> <window id> | read <pid> <window id> | list <pid> | source <id|->
#include <ApplicationServices/ApplicationServices.h>
#include <Carbon/Carbon.h>
#include <stdio.h>
extern AXError _AXUIElementGetWindow(AXUIElementRef, CGWindowID *);
static CFTypeRef get(AXUIElementRef e, CFStringRef a) { CFTypeRef v = NULL; AXUIElementCopyAttributeValue(e, a, &v); return v; }
static AXUIElementRef window(pid_t pid, CGWindowID want) {
  AXUIElementRef app = AXUIElementCreateApplication(pid);
  CFArrayRef all = get(app, kAXWindowsAttribute);
  for (CFIndex i = 0; all && i < CFArrayGetCount(all); i++) { CGWindowID id = 0; AXUIElementRef w = (void *)CFArrayGetValueAtIndex(all, i);
    _AXUIElementGetWindow(w, &id); CFTypeRef m = get(w, kAXMainAttribute); if (!want) printf("window %u main %d\n", id, m == kCFBooleanTrue); if (want && id == want) return w; }
  return NULL;
}
int main(int c, char **v) {
  if (!strcmp(v[1], "source")) {
    CFArrayRef l = TISCreateInputSourceList(NULL, true);
    for (CFIndex i = 0; i < CFArrayGetCount(l); i++) { TISInputSourceRef s = (void *)CFArrayGetValueAtIndex(l, i); char b[200];
      CFStringGetCString(TISGetInputSourceProperty(s, kTISPropertyInputSourceID), b, 200, kCFStringEncodingUTF8);
      if (!strcmp(b, v[2])) printf("%s enable %d select %d\n", b, TISEnableInputSource(s), TISSelectInputSource(s)); }
    TISInputSourceRef cur = TISCopyCurrentKeyboardInputSource(); char b[200];
    CFStringGetCString(TISGetInputSourceProperty(cur, kTISPropertyInputSourceID), b, 200, kCFStringEncodingUTF8); printf("current %s\n", b); return 0; }
  pid_t pid = atoi(v[2]); if (!strcmp(v[1], "list")) { window(pid, 0); return 0; }
  AXUIElementRef w = window(pid, atoi(v[3])); if (!w) { puts("not found"); return 1; }
  CFAbsoluteTime t = CFAbsoluteTimeGetCurrent();
  printf("main %d raise %d\n", AXUIElementSetAttributeValue(w, kAXMainAttribute, kCFBooleanTrue), AXUIElementPerformAction(w, kAXRaiseAction));
  for (int i = 0; i < 100; i++) { CFTypeRef m = get(w, kAXMainAttribute); if (m == kCFBooleanTrue) break; usleep(5000); }
  printf("main after %.0f ms: %d\n", (CFAbsoluteTimeGetCurrent() - t) * 1000, get(w, kAXMainAttribute) == kCFBooleanTrue);
}
