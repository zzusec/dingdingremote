#include <ApplicationServices/ApplicationServices.h>
#include <unistd.h>
#include <stdio.h>
// post <pid> text <utf8> | key <code> [flags]
int main(int c, char **v) {
  pid_t pid = atoi(v[1]);
  if (!strcmp(v[2], "trusted")) { printf("accessibility=%d post=%d\n", AXIsProcessTrusted(), CGPreflightPostEventAccess()); return 0; }
  CGEventSourceRef src = CGEventSourceCreate(kCGEventSourceStatePrivate);
  UniChar u[64]; CFIndex n = 0; CGKeyCode code = 255; CGEventFlags flags = 0;
  if (!strcmp(v[2], "text")) {
    CFStringRef s = CFStringCreateWithCString(NULL, v[3], kCFStringEncodingUTF8);
    n = CFStringGetLength(s); CFStringGetCharacters(s, CFRangeMake(0, n), u);
  } else { code = atoi(v[3]); if (c > 4) flags = strtoull(v[4], 0, 0); }
  for (int down = 1; down >= 0; down--) {
    CGEventRef e = CGEventCreateKeyboardEvent(src, code, down);
    CGEventSetFlags(e, flags);
    if (n) CGEventKeyboardSetUnicodeString(e, n, u);
    CGEventPostToPid(pid, e); CFRelease(e); usleep(8000);
  }
  return 0;
}
