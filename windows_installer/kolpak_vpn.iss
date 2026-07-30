; Inno Setup script for "Колпак VPN" (Windows desktop).
; Built in CI by .github/workflows/build-windows-installer.yml, which runs
; `flutter build windows --release`, drops xray.exe next to the built exe,
; then compiles this script with ISCC. Not meant to be run by hand outside
; that pipeline (the #define paths below assume the CI working directory).

#define AppName "Колпак VPN"
#define AppVersion "1.0.0"
#define AppPublisher "Kolpak VPN"
#define AppExeName "kolpak_vpn.exe"
#define BuildDir "..\build\windows\x64\runner\Release"

[Setup]
AppId={{C6C2B6C6-6B8A-4F0E-9E1B-3B7B4B7C2A11}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher={#AppPublisher}
DefaultDirName={autopf}\{#AppName}
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
OutputDir=..\dist
OutputBaseFilename=KolpakVPN-Setup-x64
Compression=lzma2
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
SetupIconFile=app_icon.ico
UninstallDisplayIcon={app}\{#AppExeName}
WizardStyle=modern
PrivilegesRequired=lowest

[Languages]
Name: "russian"; MessagesFile: "compiler:Languages\Russian.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "{#BuildDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#AppName}"; Filename: "{app}\{#AppExeName}"
Name: "{group}\{cm:UninstallProgram,{#AppName}}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExeName}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
; xray-core and the local proxy leave nothing behind on their own, but clean
; up any config it wrote under the user's temp dir just in case.
Type: filesandordirs; Name: "{localappdata}\Temp\kolpak_vpn_*"
