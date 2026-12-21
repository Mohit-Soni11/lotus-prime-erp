$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..\..\..')).Path
$build = Join-Path $root 'build\printing-tests'
$vs = Get-ChildItem 'C:\Program Files\Microsoft Visual Studio\*\*\Common7\Tools\VsDevCmd.bat' |
    Sort-Object FullName -Descending | Select-Object -First 1
if (-not $vs) { throw 'Visual Studio C++ tools are required.' }
$originalPath = $env:PATH
Push-Location -LiteralPath $root
try {
    if (-not (Test-Path -LiteralPath 'build\windows\x64\pdfium-src\bin\pdfium.dll')) {
        throw 'Build the Windows application to prepare Flutter and PDFium headers.'
    }
    [void][IO.Directory]::CreateDirectory($build)
    $env:PATH = (Resolve-Path 'build/windows/x64/pdfium-src/bin').Path + ';' + $env:PATH
    $compile = @(
        ('call "' + $vs.FullName + '" -arch=x64 -no_logo && cl /nologo /std:c++17 /EHsc /MD /O2 /DUNICODE /D_UNICODE')
        '/Iwindows\flutter\ephemeral\.plugin_symlinks\printing\windows'
        '/Iwindows\flutter\ephemeral /Iwindows\flutter\ephemeral\cpp_client_wrapper\include'
        '/Ibuild\windows\x64\pdfium-src\include windows\printing\tests\print_job_resources.cpp'
        '/Fobuild\printing-tests\jobs.obj /Febuild\printing-tests\jobs.exe'
        '/link build\windows\x64\pdfium-src\lib\pdfium.dll.lib gdi32.lib user32.lib winspool.lib comdlg32.lib shell32.lib ole32.lib'
    ) -join ' '
    & cmd.exe /d /c $compile
    if ($LASTEXITCODE -ne 0) { throw 'Native test compilation failed.' }
    & (Join-Path $build 'jobs.exe')
    if ($LASTEXITCODE -ne 0) { throw "Printer resource test failed with exit code $LASTEXITCODE." }
} finally {
    $env:PATH = $originalPath
    Pop-Location
}
