#include "single_instance.h"

namespace {

#ifdef NDEBUG
constexpr const wchar_t kMutexName[] = L"Global\\DualityVPN-38A351AC-9240-4593-BBE3-4184AC616693";
constexpr const wchar_t kWindowMark[] = L"DualityVPN-38A351AC-9240-4593-BBE3-4184AC616693";
#else
constexpr const wchar_t kMutexName[] = L"Global\\DualityVPN-38A351AC-9240-4593-BBE3-4184AC616693-debug";
constexpr const wchar_t kWindowMark[] = L"DualityVPN-38A351AC-9240-4593-BBE3-4184AC616693-debug";
#endif

BOOL CALLBACK FindMarkedWindow(HWND window, LPARAM found) {
  if (::GetPropW(window, kWindowMark) == nullptr) {
    return TRUE;
  }
  *reinterpret_cast<HWND*>(found) = window;
  return FALSE;
}

// The first app may still be starting: its window comes a moment after its mutex.
void BringRunningAppToFront() {
  for (int attempt = 0; attempt < 30; ++attempt) {
    HWND window = nullptr;
    ::EnumWindows(FindMarkedWindow, reinterpret_cast<LPARAM>(&window));
    if (window != nullptr) {
      // A window not shown yet shows itself after its first frame.
      if (::IsIconic(window)) {
        ::ShowWindow(window, SW_RESTORE);
      }
      ::SetForegroundWindow(window);
      return;
    }
    ::Sleep(100);
  }
}

}  // namespace

bool ClaimSingleInstance() {
  // The handle is never closed on purpose: the mutex is held until the process ends.
  HANDLE mutex = ::CreateMutexW(nullptr, FALSE, kMutexName);
  const DWORD error = ::GetLastError();
  // Access denied: the mutex exists, created by an app of another user.
  if (error == ERROR_ALREADY_EXISTS || (mutex == nullptr && error == ERROR_ACCESS_DENIED)) {
    BringRunningAppToFront();
    return false;
  }
  // Any other failure: run rather than refuse to start.
  return true;
}

void MarkInstanceWindow(HWND window) {
  ::SetPropW(window, kWindowMark, reinterpret_cast<HANDLE>(1));
}
