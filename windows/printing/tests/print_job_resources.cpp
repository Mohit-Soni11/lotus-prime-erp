// Standalone Windows regression test. The dialog never reaches a real printer.
#include "../print_job.h"
#include "printing.h"
#include <commdlg.h>
#include <iostream>

namespace {
HGLOBAL mode, names;
int cancellations = 0;
BOOL cancelDialog(PRINTDLGW* dialog) {
  mode = dialog->hDevMode;
  if (!mode) mode = GlobalAlloc(GHND, sizeof(DEVMODEW));
  names = GlobalAlloc(GHND, sizeof(DEVNAMES));
  dialog->hDevMode = mode;
  dialog->hDevNames = names;
  dialog->hDC = CreateCompatibleDC(nullptr);
  if (!mode || !names || !dialog->hDC) std::abort();
  return FALSE;
}
}

#undef PrintDlg
#define PrintDlg cancelDialog
#include "../print_job.cpp"
#undef PrintDlg

namespace nfet {
Printing::Printing() = default;
Printing::~Printing() = default;
void Printing::onCompleted(PrintJob*, bool success, const std::string&) {
  if (success) std::abort();
  ++cancellations;
}
void Printing::onLayout(PrintJob*, double, double, double, double, double,
                        double) { std::abort(); }
void Printing::onPageRasterEnd(PrintJob*, const std::string&) { std::abort(); }
void Printing::onPageRasterized(std::vector<uint8_t>, int, int, PrintJob*) {
  std::abort();
}
}

int main() {
  nfet::Printing adapter;
  const auto process = GetCurrentProcess();
  DWORD baseline = 0;
  constexpr int cycles = 2000;
  for (int i = 0; i <= cycles; ++i) {
    {
      nfet::PrintJob job(&adapter, i);
      if (job.printPdf("resource test", "", 210, 400, i % 2 != 0, false)) return 1;
    }
    if (GlobalFlags(mode) != GMEM_INVALID_HANDLE ||
        GlobalFlags(names) != GMEM_INVALID_HANDLE) return 2;
    if (i == 0) baseline = GetGuiResources(process, GR_GDIOBJECTS);
  }
  const DWORD after = GetGuiResources(process, GR_GDIOBJECTS);
  std::cout << cycles << " cancellations. GDI objects before " << baseline
            << ", after " << after << ". Both memory handles released each cycle.\n";
  return (after == baseline && cancellations == cycles + 1) ? 0 : 3;
}
