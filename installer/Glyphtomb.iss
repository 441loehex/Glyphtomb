#define AppName "Glyphtomb"
#define AppVersion "0.1.0-alpha.1"
#define AppExe "Glyphtomb.exe"

[Setup]
AppId={{39D6E4E6-F2AA-4C89-85AD-7A311F4B2D28}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher=Glyphtomb contributors
DefaultDirName={localappdata}\Programs\Glyphtomb
DefaultGroupName=Glyphtomb
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
OutputDir=..\build\release
OutputBaseFilename=Glyphtomb-Setup-x64
Compression=lzma2/ultra64
SolidCompression=yes
WizardStyle=modern
UninstallDisplayIcon={app}\{#AppExe}
CloseApplications=yes
RestartApplications=no

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; GroupDescription: "Additional shortcuts:"; Flags: unchecked

[Files]
Source: "..\build\windows\{#AppExe}"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\README.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\content\fonts\LICENSE-DejaVu.txt"; DestDir: "{app}\Notices"; Flags: ignoreversion

[Icons]
Name: "{group}\Glyphtomb"; Filename: "{app}\{#AppExe}"
Name: "{autodesktop}\Glyphtomb"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExe}"; Description: "Launch Glyphtomb"; Flags: postinstall nowait skipifsilent
