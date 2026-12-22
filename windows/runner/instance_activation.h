#pragma once

#include <windows.h>

// Serialize the window registration only. The database lease is authoritative.
class InstanceActivation {
 public:
  explicit InstanceActivation(bool interactive);
  ~InstanceActivation();
  InstanceActivation(const InstanceActivation&) = delete;
  InstanceActivation& operator=(const InstanceActivation&) = delete;

  bool ActivateExisting() const;
  void Register(HWND window);

 private:
  HANDLE gate_ = nullptr;
  void Release();
};
