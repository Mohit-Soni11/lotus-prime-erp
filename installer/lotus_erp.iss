#ifndef AppVersion
  #define AppVersion "1.0.36"
#endif
#ifndef ProductName
  #define ProductName "Lotus ERP"
#endif
#ifndef ProductId
  #define ProductId "LotusERP.Desktop"
#endif
#ifndef ReleaseDir
  #define ReleaseDir "..\build\windows\x64\runner\Release"
#endif
#ifndef InstallerOutputDir
  #define InstallerOutputDir "..\dist"
#endif

[Setup]
AppId={#ProductId}
AppName={#ProductName}
AppVersion={#AppVersion}
VersionInfoVersion={#AppVersion}.0
VersionInfoDescription={#ProductName} Setup {#AppVersion}
AppVerName={#ProductName} {#AppVersion}
AppPublisher=Lotus ERP
#ifdef LotusSign
SignTool=LotusPublisher
SignedUninstaller=yes
#endif
DefaultDirName={localappdata}\Programs\{#ProductName}
DefaultGroupName={#ProductName}
UsePreviousAppDir=yes
DisableDirPage=yes
UninstallFilesDir={code:UninstallDirectory}
DisableWelcomePage=no
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
DisableProgramGroupPage=yes
OutputDir={#InstallerOutputDir}
#ifdef InstallerBaseName
OutputBaseFilename={#InstallerBaseName}
#else
OutputBaseFilename=Lotus Installation
#endif
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
WizardImageFile=artwork\welcome.bmp
WizardSmallImageFile=artwork\header.bmp
WizardImageStretch=yes
CloseApplications=yes
RestartApplications=no
UninstallDisplayName={#ProductName}
UninstallDisplayIcon={app}\Application\lotus_erp.exe
SetupIconFile=..\windows\runner\resources\app_icon.ico

[Messages]
UninstallAppFullTitle=Uninstall %1
ConfirmUninstall=Continue uninstalling %1 with your selected options?
UninstallStatusLabel=Removing %1 and applying your selected data preferences.
UninstalledAll=%1 has been uninstalled.
UninstalledMost=Some %1 files could not be removed. Close the application and check the remaining folders before reinstalling.

[Tasks]
Name: "desktopicon"; Description: "Create a {#ProductName} desktop shortcut"; GroupDescription: "Shortcuts:"

[Files]
Source: "{#ReleaseDir}\lotus_erp.exe"; DestDir: "{app}\Application"; Flags: ignoreversion
Source: "{#ReleaseDir}\*.dll"; DestDir: "{app}\Application"; Flags: ignoreversion
Source: "{#ReleaseDir}\data\*"; DestDir: "{app}\Application\data"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#ProductName}"; Filename: "{app}\Application\lotus_erp.exe"
Name: "{autodesktop}\{#ProductName}"; Filename: "{app}\Application\lotus_erp.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\Application\lotus_erp.exe"; Description: "Launch Lotus ERP"; Flags: nowait postinstall skipifsilent

[Code]
#include "scripts\update_safety.iss"
#include "scripts\uninstall_storage.iss"
