#ifndef RUNNER_SINGLE_INSTANCE_H_
#define RUNNER_SINGLE_INSTANCE_H_

#include <windows.h>

// One app on the computer at a time. The tunnel adapter has one name for the whole machine
// (DualityTunnel), and two apps would take it from each other; the app runs elevated, so a
// second copy could also be started from another user session. The first app holds a
// machine-wide mutex (Global\...) for as long as it runs.
//
// A debug build uses another mutex than a release build, so that a test build can run next to
// an installed app.

// Takes the mutex. Returns false when another app holds it: that app's window has been
// brought to the front, and this process should exit at once, before the Flutter engine starts.
bool ClaimSingleInstance();

// Marks the window of this app, so that a second start finds it (and not the window of another
// Flutter app, or of an older build without this mark).
void MarkInstanceWindow(HWND window);

#endif  // RUNNER_SINGLE_INSTANCE_H_
