; The Windows installer. tools\build_windows.ps1 exports the game and then runs this with Inno Setup 6.
; It installs for one user without asking for administrator rights; the first page offers "for all users".
; Saves are in %APPDATA%\Godot\app_userdata and are never touched, neither by an update nor by the uninstaller.

#ifndef Version
  #error Give the version: ISCC /DVersion=0.19.0 installer.iss
#endif
#define Game "Bloodline: The Last Promise"
; File names cannot hold a colon.
#define ShortName "Bloodline - The Last Promise"

[Setup]
; Never change AppId: Windows recognises older versions by it.
AppId={{6E0B7B0C-5B0E-4C39-9C55-0D8B1F6A2E71}
AppName={#Game}
AppVersion={#Version}
AppVerName={#Game} {#Version}
AppPublisher=Godfrey Mkandawire
AppCopyright=Copyright 2026 Godfrey Mkandawire
VersionInfoVersion={#Version}.0
DefaultDirName={autopf}\Bloodline The Last Promise
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
SetupIconFile=tools\windows\bloodline.ico
UninstallDisplayIcon={app}\Bloodline.exe
UninstallDisplayName={#Game}
WizardStyle=modern
Compression=lzma2/max
SolidCompression=yes
SourceDir=..\..
OutputDir=builds
OutputBaseFilename=bloodline-{#Version}-setup

[Tasks]
Name: desktopicon; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "builds\windows\Bloodline.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "builds\windows\Bloodline.pck"; DestDir: "{app}"; Flags: ignoreversion
Source: "LICENSE"; DestDir: "{app}"; DestName: "License.txt"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\{#ShortName}"; Filename: "{app}\Bloodline.exe"
Name: "{autodesktop}\{#ShortName}"; Filename: "{app}\Bloodline.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\Bloodline.exe"; Description: "{cm:LaunchProgram,{#Game}}"; Flags: nowait postinstall skipifsilent
