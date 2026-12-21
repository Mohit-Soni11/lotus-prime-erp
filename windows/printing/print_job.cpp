// Lotus ERP modifications to printing 5.14.3: resource ownership and error handling.
/*
 * Copyright (C) 2017, David PHAM-VAN <dev.nfet.net@gmail.com>
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

#include "print_job.h"

#include "printing.h"

#include <fpdfview.h>
#include <objbase.h>
#include <shlobj.h>
#include <shlwapi.h>
#include <tchar.h>
#include <codecvt>
#include <fstream>
#include <iterator>
#include <numeric>

namespace nfet {

const auto pdfDpi = 72;

std::string toUtf8(std::wstring wstr) {
  int cbMultiByte = WideCharToMultiByte(CP_UTF8, 0, wstr.c_str(), -1, nullptr,
                                        0, nullptr, nullptr);
  LPSTR lpMultiByteStr = (LPSTR)malloc(cbMultiByte);
  cbMultiByte =
      WideCharToMultiByte(CP_UTF8, 0, wstr.c_str(), -1, lpMultiByteStr,
                          cbMultiByte, nullptr, nullptr);
  std::string ret = lpMultiByteStr;
  free(lpMultiByteStr);
  return ret;
}

std::string toUtf8(TCHAR* tstr) {
#ifndef UNICODE
#error "Non unicode build not supported"
#endif

  if (!tstr) {
    return std::string{};
  }

  return toUtf8(std::wstring{tstr});
}

std::wstring fromUtf8(std::string str) {
  auto len = MultiByteToWideChar(CP_UTF8, 0, str.c_str(),
                                 static_cast<int>(str.length()), nullptr, 0);
  if (len <= 0) {
    return L"";
  }

  auto wstr = std::wstring{};
  wstr.resize(len);
  MultiByteToWideChar(CP_UTF8, 0, str.c_str(), static_cast<int>(str.length()),
                      &wstr[0], len);

  return wstr;
}

PrintJob::PrintJob(Printing* printing, int index)
    : printing{printing}, index{index} {}

PrintJob::~PrintJob() {
  if (hDC) DeleteDC(hDC);
  if (hDevNames) GlobalFree(hDevNames);
  if (hDevMode) GlobalFree(hDevMode);
}

bool PrintJob::printPdf(const std::string& name,
                        std::string printer,
                        double width,
                        double height,
                        bool usePrinterSettings, bool monochrome) {
  grayscale = monochrome;
  documentName = name;

  DEVMODE* dm = nullptr;
  if (!usePrinterSettings) {
    const auto extra = printer.empty() ? 0 :
        DeviceCapabilities(fromUtf8(printer).c_str(), nullptr, DC_EXTRA, nullptr, nullptr);
    if (extra < 0 || extra > 65535) {
      cancelJob("Unable to read printer capabilities.");
      return false;
    }
    hDevMode = GlobalAlloc(GHND, sizeof(DEVMODE) + extra);
    dm = static_cast<DEVMODE*>(GlobalLock(hDevMode));
    if (!dm) {
      cancelJob("Unable to allocate printer settings.");
      return false;
    }
    dm->dmSize = sizeof(DEVMODE);
    dm->dmDriverExtra = static_cast<WORD>(extra);
    dm->dmFields =
        DM_ORIENTATION | DM_PAPERSIZE | DM_PAPERLENGTH | DM_PAPERWIDTH;
    dm->dmPaperSize = 0;
    if (width > height) {
      dm->dmOrientation = DMORIENT_LANDSCAPE;
      dm->dmPaperWidth = static_cast<short>(round(height * 254 / pdfDpi));
      dm->dmPaperLength = static_cast<short>(round(width * 254 / pdfDpi));
    } else {
      dm->dmOrientation = DMORIENT_PORTRAIT;
      dm->dmPaperWidth = static_cast<short>(round(width * 254 / pdfDpi));
      dm->dmPaperLength = static_cast<short>(round(height * 254 / pdfDpi));
    }
  }

  if (printer.empty()) {
    PRINTDLG pd;

    // Initialize PRINTDLG
    ZeroMemory(&pd, sizeof(pd));
    pd.lStructSize = sizeof(pd);

    // Initialize PRINTDLG
    pd.hwndOwner = nullptr;
    if (dm) GlobalUnlock(hDevMode);
    pd.hDevMode = hDevMode;
    pd.hDevNames = nullptr;  // Don't forget to free or store hDevNames.
    pd.hDC = nullptr;
    pd.Flags = PD_USEDEVMODECOPIES | PD_RETURNDC | PD_PRINTSETUP |
               PD_NOSELECTION | PD_NOPAGENUMS;
    pd.nCopies = 1;
    pd.nFromPage = 0xFFFF;
    pd.nToPage = 0xFFFF;
    pd.nMinPage = 1;
    pd.nMaxPage = 0xFFFF;

    auto r = PrintDlg(&pd);

    hDC = pd.hDC;
    hDevMode = pd.hDevMode;
    hDevNames = pd.hDevNames;
    if (!r || !hDC) {
      cancelJob(CommDlgExtendedError() ? "Printer dialog failed." : "");
      return false;
    }

  } else {
    hDC = CreateDC(TEXT("WINSPOOL"), fromUtf8(printer).c_str(), nullptr, dm);
    if (dm) GlobalUnlock(hDevMode);
    if (!hDC) {
      cancelJob("Unable to connect to the selected printer.");
      return false;
    }
  }

  auto dpiX = static_cast<double>(GetDeviceCaps(hDC, LOGPIXELSX)) / pdfDpi;
  auto dpiY = static_cast<double>(GetDeviceCaps(hDC, LOGPIXELSY)) / pdfDpi;
  auto pageWidth =
      static_cast<double>(GetDeviceCaps(hDC, PHYSICALWIDTH)) / dpiX;
  auto pageHeight =
      static_cast<double>(GetDeviceCaps(hDC, PHYSICALHEIGHT)) / dpiY;
  auto printableWidth = static_cast<double>(GetDeviceCaps(hDC, HORZRES)) / dpiX;
  auto printableHeight =
      static_cast<double>(GetDeviceCaps(hDC, VERTRES)) / dpiY;
  auto marginLeft =
      static_cast<double>(GetDeviceCaps(hDC, PHYSICALOFFSETX)) / dpiX;
  auto marginTop =
      static_cast<double>(GetDeviceCaps(hDC, PHYSICALOFFSETY)) / dpiY;
  auto marginRight = pageWidth - printableWidth - marginLeft;
  auto marginBottom = pageHeight - printableHeight - marginTop;

  printing->onLayout(this, pageWidth, pageHeight, marginLeft, marginTop,
                     marginRight, marginBottom);
  return true;
}

std::vector<Printer> PrintJob::listPrinters() {
  std::vector<TCHAR> defaultPrinter;
  DWORD size = 0;
  GetDefaultPrinter(nullptr, &size);

  defaultPrinter.resize(size);
  if (!size || !GetDefaultPrinter(defaultPrinter.data(), &size)) {
    size = 0;
  }

  auto printers = std::vector<Printer>{};
  DWORD needed = 0;
  DWORD returned = 0;
  const auto flags = PRINTER_ENUM_LOCAL | PRINTER_ENUM_CONNECTIONS;

  EnumPrinters(flags, nullptr, 2, nullptr, 0, &needed, &returned);

  auto buffer = (PRINTER_INFO_2*)malloc(needed);
  if (!buffer) {
    return printers;
  }

  auto result = EnumPrinters(flags, nullptr, 2, (LPBYTE)buffer, needed, &needed,
                             &returned);

  if (result == 0) {
    free(buffer);
    return printers;
  }

  for (DWORD i = 0; i < returned; i++) {
    printers.push_back(Printer{
        toUtf8(buffer[i].pPrinterName), toUtf8(buffer[i].pPrinterName),
        toUtf8(buffer[i].pDriverName), toUtf8(buffer[i].pLocation),
        toUtf8(buffer[i].pComment),
        size > 0 && _tcsncmp(buffer[i].pPrinterName, defaultPrinter.data(), size) == 0,
        (buffer[i].Status &
         (PRINTER_STATUS_NOT_AVAILABLE | PRINTER_STATUS_ERROR |
          PRINTER_STATUS_OFFLINE | PRINTER_STATUS_PAUSED)) == 0});
  }

  free(buffer);

  return printers;
}

void PrintJob::writeJob(const std::vector<uint8_t>& data) {
  auto dpiX = static_cast<double>(GetDeviceCaps(hDC, LOGPIXELSX)) / pdfDpi;
  auto dpiY = static_cast<double>(GetDeviceCaps(hDC, LOGPIXELSY)) / pdfDpi;

  DOCINFO docInfo;

  ZeroMemory(&docInfo, sizeof(docInfo));
  docInfo.cbSize = sizeof(docInfo);

  auto docName = fromUtf8(documentName);
  docInfo.lpszDocName = docName.c_str();

  if (StartDoc(hDC, &docInfo) <= 0) {
    cancelJob("Windows could not start the print job.");
    return;
  }

  FPDF_LIBRARY_CONFIG config;
  config.version = 2;
  config.m_pUserFontPaths = nullptr;
  config.m_pIsolate = nullptr;
  config.m_v8EmbedderSlot = 0;
  FPDF_InitLibraryWithConfig(&config);

  auto doc = FPDF_LoadMemDocument64(data.data(), data.size(), nullptr);
  if (!doc) {
    FPDF_DestroyLibrary();
    AbortDoc(hDC);
    cancelJob("The print document is unreadable.");
    return;
  }

  auto pages = FPDF_GetPageCount(doc);
  auto marginLeft = GetDeviceCaps(hDC, PHYSICALOFFSETX);
  auto marginTop = GetDeviceCaps(hDC, PHYSICALOFFSETY);

  bool ok = pages > 0;
  for (auto pageNum = 0; ok && pageNum < pages; pageNum++) {
    if (StartPage(hDC) <= 0) {
      ok = false;
      break;
    }

    auto page = FPDF_LoadPage(doc, pageNum);
    if (!page) {
      ok = false;
      break;
    }

    auto pdfWidth = FPDF_GetPageWidth(page);
    auto pdfHeight = FPDF_GetPageHeight(page);

    int bWidth = static_cast<int>(pdfWidth * dpiX);
    int bHeight = static_cast<int>(pdfHeight * dpiY);

    FPDF_RenderPage(hDC, page, -marginLeft, -marginTop, bWidth, bHeight, 0,
                    FPDF_ANNOT | FPDF_PRINTING | (grayscale ? FPDF_GRAYSCALE : 0));
    FPDF_ClosePage(page);
    ok = EndPage(hDC) > 0;
  }

  FPDF_CloseDocument(doc);
  FPDF_DestroyLibrary();

  if (!ok || EndDoc(hDC) <= 0) {
    AbortDoc(hDC);
    cancelJob("Windows could not finish the print job.");
    return;
  }
  printing->onCompleted(this, true, "");
}

void PrintJob::cancelJob(const std::string& error) {
  printing->onCompleted(this, false, error);
}

namespace {
bool ensureCacheFolder(const std::wstring& path) {
  if (!CreateDirectoryW(path.c_str(), nullptr) &&
      GetLastError() != ERROR_ALREADY_EXISTS) return false;
  const DWORD attrs = GetFileAttributesW(path.c_str());
  return attrs != INVALID_FILE_ATTRIBUTES &&
         (attrs & FILE_ATTRIBUTE_DIRECTORY) &&
         !(attrs & FILE_ATTRIBUTE_REPARSE_POINT);
}
}  // namespace

bool PrintJob::sharePdf(const std::vector<uint8_t>& data, const std::string& name) {
  auto leaf = fromUtf8(name);
  if (leaf.size() <= 4 || leaf.size() > 128 ||
      leaf.find_first_of(L"/\\:*?\"<>|") != std::wstring::npos ||
      leaf.find(L'\0') != std::wstring::npos ||
      _wcsicmp(leaf.c_str() + leaf.size() - 4, L".pdf") != 0) {
    leaf = L"document.pdf";
  }

  wchar_t temp[MAX_PATH + 1]{};
  DWORD size = GetEnvironmentVariableW(L"TEMP", temp, MAX_PATH + 1);
  if (!size) size = GetTempPathW(MAX_PATH + 1, temp);
  if (!size || size > MAX_PATH) return false;

  GUID id{};
  wchar_t token[40]{};
  if (FAILED(CoCreateGuid(&id)) || !StringFromGUID2(id, token, 40)) return false;
  const auto root = std::wstring(temp) + L"\\Lotus ERP Cache";
  const auto shares = root + L"\\Shares";
  const auto session = shares + L"\\session_lotus_v1_" + token;
  if (!ensureCacheFolder(root) || !ensureCacheFolder(shares) ||
      !CreateDirectoryW(session.c_str(), nullptr)) return false;

  if (session.size() + leaf.size() + 2 > MAX_PATH) leaf = L"document.pdf";
  const auto filename = session + L"\\" + leaf;
  std::ofstream output(filename.c_str(), std::ios::binary);
  output.write(reinterpret_cast<const char*>(data.data()),
               static_cast<std::streamsize>(data.size()));
  output.close();
  if (!output) return false;
  SHELLEXECUTEINFOW info{};
  info.cbSize = sizeof(info);
  info.lpVerb = L"open";
  info.lpFile = filename.c_str();
  info.nShow = SW_SHOWDEFAULT;
  return ShellExecuteExW(&info) == TRUE;
}

void PrintJob::pickPrinter(void* result) {}

void PrintJob::rasterPdf(const std::vector<uint8_t>& data,
                         std::vector<int> pages,
                         double scale) {
  FPDF_LIBRARY_CONFIG config;
  config.version = 2;
  config.m_pUserFontPaths = nullptr;
  config.m_pIsolate = nullptr;
  config.m_v8EmbedderSlot = 0;
  FPDF_InitLibraryWithConfig(&config);

  auto doc = FPDF_LoadMemDocument64(data.data(), data.size(), nullptr);
  if (!doc) {
    FPDF_DestroyLibrary();
    printing->onPageRasterEnd(this, "Cannot raster a malformed PDF file");
    return;
  }

  auto pageCount = FPDF_GetPageCount(doc);

  if (pages.size() == 0) {
    // Use all pages
    pages.resize(pageCount);
    std::iota(std::begin(pages), std::end(pages), 0);
  }

  for (auto n : pages) {
    if (n < 0 || n >= pageCount) {
      continue;
    }

    auto page = FPDF_LoadPage(doc, n);
    if (!page) {
      continue;
    }

    auto width = FPDF_GetPageWidth(page);
    auto height = FPDF_GetPageHeight(page);

    // A preview also needs an RGBA buffer and a Flutter channel payload.
    constexpr double maxPreviewPixels = 32.0 * 1024 * 1024;
    if (!(width * scale >= 1 && height * scale >= 1 &&
          width * scale * height * scale <= maxPreviewPixels)) {
      FPDF_ClosePage(page);
      FPDF_CloseDocument(doc);
      FPDF_DestroyLibrary();
      printing->onPageRasterEnd(this, "Preview too large. Reduce the preview resolution.");
      return;
    }
    auto bWidth = static_cast<int>(width * scale);
    auto bHeight = static_cast<int>(height * scale);

    auto bitmap = FPDFBitmap_Create(bWidth, bHeight, 1);
    if (!bitmap) {
      FPDF_ClosePage(page);
      FPDF_CloseDocument(doc);
      FPDF_DestroyLibrary();
      printing->onPageRasterEnd(this, "Insufficient memory for PDF preview.");
      return;
    }
    FPDFBitmap_FillRect(bitmap, 0, 0, bWidth, bHeight, 0x00ffffff);

    FPDF_RenderPageBitmap(bitmap, page, 0, 0, bWidth, bHeight, 0,
                          FPDF_ANNOT | FPDF_LCD_TEXT);

    uint8_t* p = static_cast<uint8_t*>(FPDFBitmap_GetBuffer(bitmap));
    auto stride = FPDFBitmap_GetStride(bitmap);
    size_t l = static_cast<size_t>(bHeight) * stride;

    // BGRA to RGBA conversion
    for (auto y = 0; y < bHeight; y++) {
      auto offset = y * stride;
      for (auto x = 0; x < bWidth; x++) {
        auto t = p[offset];
        p[offset] = p[offset + 2];
        p[offset + 2] = t;
        offset += 4;
      }
    }

    printing->onPageRasterized(std::vector<uint8_t>{p, p + l}, bWidth, bHeight,
                               this);

    FPDFBitmap_Destroy(bitmap);
    FPDF_ClosePage(page);
  }

  FPDF_CloseDocument(doc);

  FPDF_DestroyLibrary();

  printing->onPageRasterEnd(this, "");
}

std::map<std::string, bool> PrintJob::printingInfo() {
  return std::map<std::string, bool>{
      {"directPrint", true},     {"dynamicLayout", true}, {"canPrint", true},
      {"canListPrinters", true}, {"canShare", true},      {"canRaster", true},
  };
}

}  // namespace nfet
