#include "instance_activation.h"

#include <string>

namespace {
constexpr wchar_t kWindowMarker[] = L"LotusERP.Interactive.1";

struct Search {
  std::wstring path;
  HWND match = nullptr;
};

BOOL CALLBACK FindInteractiveWindow(HWND window, LPARAM data) {
  if (!GetPropW(window, kWindowMarker)) return TRUE;
  DWORD pid = 0;
  GetWindowThreadProcessId(window, &pid);
  if (!pid || pid == GetCurrentProcessId()) return TRUE;
  HANDLE process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid);
  if (!process) return TRUE;
  auto& search = *reinterpret_cast<Search*>(data);
  std::wstring path(32768, L'\0');
  DWORD size = static_cast<DWORD>(path.size());
  const bool same = QueryFullProcessImageNameW(process, 0, path.data(), &size) &&
                    _wcsicmp(path.c_str(), search.path.c_str()) == 0;
  CloseHandle(process);
  if (!same) return TRUE;
  search.match = window;
  return FALSE;
}
}  // namespace

InstanceActivation::InstanceActivation(bool interactive) {
  if (!interactive) return;
  HANDLE mutex = CreateMutexW(nullptr, FALSE, L"Local\\LotusERP.WindowRegistration.1");
  if (!mutex) return;
  const DWORD result = WaitForSingleObject(mutex, 5000);
  if (result == WAIT_OBJECT_0 || result == WAIT_ABANDONED) {
    gate_ = mutex;
  } else {
    CloseHandle(mutex);
  }
}

InstanceActivation::~InstanceActivation() { Release(); }

void InstanceActivation::Release() {
  if (gate_) {
    ReleaseMutex(gate_);
    CloseHandle(gate_);
    gate_ = nullptr;
  }
}

bool InstanceActivation::ActivateExisting() const {
  Search search;
  search.path.resize(32768);
  DWORD size = static_cast<DWORD>(search.path.size());
  if (!QueryFullProcessImageNameW(GetCurrentProcess(), 0, search.path.data(),
                                  &size)) return false;
  EnumWindows(FindInteractiveWindow, reinterpret_cast<LPARAM>(&search));
  if (!search.match) return false;
  if (IsIconic(search.match)) ShowWindowAsync(search.match, SW_RESTORE);
  HWND target = GetLastActivePopup(search.match);
  if (!target || !IsWindowVisible(target)) target = search.match;
  if (!SetForegroundWindow(target)) FlashWindow(target, TRUE);
  return true;
}

void InstanceActivation::Register(HWND window) {
  SetPropW(window, kWindowMarker, reinterpret_cast<HANDLE>(static_cast<INT_PTR>(1)));
  Release();
}
