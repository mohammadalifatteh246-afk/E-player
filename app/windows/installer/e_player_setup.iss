; E-Player Windows Installer Script (Inno Setup 6)
; Automatically installs E-Player and creates Desktop + Start Menu shortcuts.

#ifndef ReleaseDir
  #define ReleaseDir "..\..\build\windows\x64\runner\Release"
#endif

#ifndef OutputDir
  #define OutputDir "..\..\build\installer"
#endif

[Setup]
AppId={{E7A8D4C2-9B31-4F8C-9E2B-6C5A1E4D8F01}
AppName=E-Player
AppVersion=1.0.0
AppPublisher=E-Player
AppPublisherURL=https://github.com/mohammadalifatteh246-afk/E-player
AppSupportURL=https://github.com/mohammadalifatteh246-afk/E-player/releases
DefaultDirName={autopf}\E-Player
DefaultGroupName=E-Player
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
OutputDir={#OutputDir}
OutputBaseFilename=E-Player-Setup
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\app.exe
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "{#ReleaseDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\E-Player"; Filename: "{app}\app.exe"; WorkingDir: "{app}"
Name: "{autodesktop}\E-Player"; Filename: "{app}\app.exe"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
Filename: "{app}\app.exe"; Description: "{cm:LaunchProgram,E-Player}"; Flags: nowait postinstall skipifsilent
