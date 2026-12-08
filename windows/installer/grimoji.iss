; Grimoji Windows installer, compiled by .github/workflows/release.yaml with ISCC.
; BuildDir is the `flutter build windows --release` output; vc_redist.x64.exe must sit
; next to this file because flutter_windows.dll needs the MSVC runtime and Flutter does
; not ship it (AppImage/deb/flatpak carry their own, Windows has no equivalent).

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#ifndef BuildDir
  #define BuildDir "..\..\build\windows\x64\runner\Release"
#endif
#ifndef OutputDir
  #define OutputDir "."
#endif

; Strip "+build" metadata - VersionInfoVersion only accepts numeric x.x.x.x
#define PlusPos Pos("+", AppVersion)
#if PlusPos > 0
  #define VersionInfoStr Copy(AppVersion, 1, PlusPos - 1)
#else
  #define VersionInfoStr AppVersion
#endif

#define MyAppName "Grimoji"
#define MyAppExeName "grimoji.exe"

[Setup]
; Never regenerate: changing this makes every new release a side-by-side install
; instead of an upgrade, and leaves the old entry in Add/Remove Programs.
AppId={{E60BCDE5-931E-4B0F-88C1-9D93D917E57B}
AppName={#MyAppName}
AppVersion={#AppVersion}
VersionInfoVersion={#VersionInfoStr}
AppPublisher="Ghetto Coders"
AppPublisherURL="https://grimoji.io"
AppSupportURL="https://grimoji.io"
AppUpdatesURL="https://github.com/urGirlkiri/grimoji/releases"
DefaultDirName={autopf}\Grimoji
DefaultGroupName={#MyAppName}
DisableProgramGroupPage=yes
AllowNoIcons=yes
LicenseFile=..\..\LICENSE
OutputDir={#OutputDir}
OutputBaseFilename=windows-setup
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayName={#MyAppName}
UninstallDisplayIcon={app}\{#MyAppExeName}
Compression=lzma2/max
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=admin
PrivilegesRequiredOverridesAllowed=dialog
CloseApplications=yes
RestartApplications=no
WizardStyle=modern

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "{#BuildDir}\*"; DestDir: "{app}"; Flags: recursesubdirs createallsubdirs ignoreversion
Source: "vc_redist.x64.exe"; DestDir: "{tmp}"; Flags: deleteafterinstall

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"
Name: "{group}\{cm:UninstallProgram,{#MyAppName}}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Run]
Filename: "{tmp}\vc_redist.x64.exe"; Parameters: "/install /quiet /norestart"; StatusMsg: "Installing the Visual C++ runtime..."; Flags: waituntilterminated
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(MyAppName, '&', '&&')}}"; WorkingDir: "{app}"; Flags: nowait postinstall skipifsilent

