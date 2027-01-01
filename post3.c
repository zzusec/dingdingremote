// post3 <pid> <escaped text>: one event with any characters
#include <ApplicationServices/ApplicationServices.h>
#include <unistd.h>
int main(int c, char **v) { UniChar u[200]; int n = 0;
  for (char *p = v[2]; *p; p++) { if (*p == '%') { u[n++] = strtol((char[]){p[1], p[2], 0}, 0, 16); p += 2; } else u[n++] = *p; }
  for (int d = 1; d >= 0; d--) { CGEventRef e = CGEventCreateKeyboardEvent(NULL, 0, d); CGEventSetFlags(e, 0); CGEventKeyboardSetUnicodeString(e, n, u); CGEventPostToPid(atoi(v[1]), e); CFRelease(e); } }
