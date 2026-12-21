// Synthetic flat installation for update regression tests only.
#ifndef IsolatedRunId
  #error A unique storage test ID is required
#endif
[Setup]
AppId=LotusERP.StorageTest.{#IsolatedRunId}
AppName=Lotus ERP Storage Test {#IsolatedRunId}
AppVersion=1.0.25
PrivilegesRequired=lowest
DefaultDirName={localappdata}\Programs\Lotus ERP Storage Test {#IsolatedRunId}
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir={#InstallerOutputDir}
OutputBaseFilename=Flat-Storage-Test
[Files]
Source: "{#ReleaseDir}\lotus_erp.exe"; DestDir: "{app}"
Source: "{#ReleaseDir}\flutter_windows.dll"; DestDir: "{app}"
Source: "{#ReleaseDir}\data\icudtl.dat"; DestDir: "{app}\data"
