; Eduxal Staff for Windows: a normal setup .exe (no zip). Installs per user, so no admin prompt,
; adds Start menu (and optional desktop) shortcuts and an uninstaller, and can start the app at the end.
; Built by .github/workflows/staff-app.yml: ISCC /DAppVersion=x.y.z /DSourceDir=<Release folder> windows.iss

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#ifndef SourceDir
  #define SourceDir "..\build\windows\x64\runner\Release"
#endif

[Setup]
AppId={{6C1F3E7A-4B7E-4D5B-9F0A-2E8D3C4B5A61}
AppName=Eduxal Staff
AppVersion={#AppVersion}
AppPublisher=Eduxal
AppPublisherURL=https://eduxal.com
DefaultDirName={localappdata}\Programs\Eduxal Staff
DefaultGroupName=Eduxal Staff
DisableProgramGroupPage=yes
DisableDirPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..
OutputBaseFilename=eduxal-staff-setup
SetupIconFile=..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\eduxal_staff.exe
UninstallDisplayName=Eduxal Staff
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes

[Tasks]
Name: "desktopicon"; Description: "Add a desktop shortcut"; GroupDescription: "Shortcuts:"

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\Eduxal Staff"; Filename: "{app}\eduxal_staff.exe"
Name: "{autodesktop}\Eduxal Staff"; Filename: "{app}\eduxal_staff.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\eduxal_staff.exe"; Description: "Open Eduxal Staff"; Flags: nowait postinstall skipifsilent
