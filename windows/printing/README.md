# Windows printing adapter

Lotus ERP pins the Flutter `printing` dependency to 5.14.3. The Windows
adapter is derived from its Apache-2.0 Windows sources. See [LICENSE](LICENSE).
The project CMake include replaces the source list on the plugin target.
Flutter still supplies the registrar, channel headers, SDK and PDFium.
Other projects and the package cache are unaffected.

## Ownership and output

- The print job releases the printer device context and both global memory
  handles. A successful dialog transfers the job to the layout callback.
  Cancellation and failed printer initialization release it immediately.
- The initial method reply acknowledges receipt. The completion callback
  reports cancellation, failure or Windows spooler acceptance.
- Grayscale requests use the PDFium render flag. The issued PDF stays intact.
- Shared Windows PDFs use unique sessions under the managed temporary cache.
  Keep the folder names in sync with AppTemporaryFiles and the uninstaller.
- The preview renderer rejects pages over 32 megapixels before allocating
  the pixel buffer and channel copies.

## Verification

Build the Windows app and run `windows/printing/tests/run_resources.ps1`
from PowerShell. It supplies a cancelled dialog with an in-memory GDI device
and two real Windows global allocations. It verifies the handles are released
per cycle and compares GDI counts across 2,000 cancellations. It sends no
jobs to printers. Flutter channel tests are in `test/issued_pdf_print_test.dart`.

On dependency upgrades compare the upstream plugin interface, enum indices,
header declarations and PDFium linkage before updating the pin. Confirm
color, grayscale, margins, cancellation and printer-offline behavior on each
supported Windows driver before distribution.
