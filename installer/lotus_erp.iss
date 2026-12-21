#ifndef AppVersion
  #define AppVersion "1.0.26"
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
ConfirmUninstall=Remove %1 from this PC?%n%nSetup will remove the program, shortcuts and temporary copies. Your business records, invoices, settings and backups will stay on this PC for reinstall.
UninstallStatusLabel=Removing %1 program files and shortcuts. Your business records will be kept.
UninstalledAll=%1 has been uninstalled.%n%nYour records, settings and backups are still on this PC. Reinstall with the same Windows account to use them again.
UninstalledMost=Some %1 program files are still in use. Close the application and restart Windows.%n%nKeep your business data and backup folders intact.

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
