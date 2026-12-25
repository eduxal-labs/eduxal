; Eduxal for Windows (the app for school owners, staff and guardians): a normal setup .exe (no zip). Installs per user, so no admin prompt,
; adds Start menu (and optional desktop) shortcuts and an uninstaller, and can start the app at the end.
; Built by .github/workflows/school-app.yml: ISCC /DAppVersion=x.y.z /DSourceDir=<Release folder> windows.iss

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#ifndef SourceDir
  #define SourceDir "..\build\windows\x64\runner\Release"
#endif

[Setup]
AppId={{A3D9E2F1-7C4B-4E8A-B5D2-1F6E9C0A7B34}
AppName=Eduxal
AppVersion={#AppVersion}
AppPublisher=Eduxal
AppPublisherURL=https://eduxal.com
DefaultDirName={localappdata}\Programs\Eduxal
DefaultGroupName=Eduxal
DisableProgramGroupPage=yes
DisableDirPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..
OutputBaseFilename=eduxal-setup
SetupIconFile=..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\eduxal.exe
UninstallDisplayName=Eduxal
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes

[Tasks]
Name: "desktopicon"; Description: "Add a desktop shortcut"; GroupDescription: "Shortcuts:"

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\Eduxal"; Filename: "{app}\eduxal.exe"
Name: "{autodesktop}\Eduxal"; Filename: "{app}\eduxal.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\eduxal.exe"; Description: "Open Eduxal"; Flags: nowait postinstall skipifsilent
