; Meridian Rush : one Setup.exe with everything inside, or a small one plus a few big data files beside it
Unicode true
!define VER "5.1.1"
!ifndef OUT
  !define OUT "..\out\MeridianRush-Setup.exe"
!endif
!include "MUI2.nsh"
!include "LogicLib.nsh"
!include "x64.nsh"
!include "FileFunc.nsh"
!include "WinVer.nsh"
!include "files.nsh"      ; made by pack.py: SIZES (empty = everything is inside the setup program), KB_ALL
Name "Meridian Rush"
OutFile "${OUT}"
InstallDir "$LOCALAPPDATA\Programs\Meridian Rush"
InstallDirRegKey HKCU "Software\Meridian\Meridian Rush" "Dir"
RequestExecutionLevel user
SetCompressor /SOLID lzma
CRCCheck on
ManifestDPIAware true
ManifestSupportedOS all
BrandingText "Meridian Rush ${VER}"
VIProductVersion "${VER}.0"
VIAddVersionKey "ProductName" "Meridian Rush"
VIAddVersionKey "CompanyName" "Meridian"
VIAddVersionKey "FileDescription" "Meridian Rush Setup"
VIAddVersionKey "FileVersion" "${VER}"
VIAddVersionKey "ProductVersion" "${VER}"
VIAddVersionKey "LegalCopyright" "Meridian Rush"
!define MUI_ICON "icon.ico"
!define MUI_UNICON "icon.ico"
!define MUI_WELCOMEFINISHPAGE_BITMAP "side.bmp"
!define MUI_UNWELCOMEFINISHPAGE_BITMAP "side.bmp"
!define MUI_HEADERIMAGE
!define MUI_HEADERIMAGE_RIGHT
!define MUI_HEADERIMAGE_BITMAP "head.bmp"
!define MUI_HEADERIMAGE_UNBITMAP "head.bmp"
!define MUI_ABORTWARNING
!define MUI_LANGDLL_REGISTRY_ROOT "HKCU"
!define MUI_LANGDLL_REGISTRY_KEY "Software\Meridian\Meridian Rush"
!define MUI_LANGDLL_REGISTRY_VALUENAME "Lang"
!define MUI_FINISHPAGE_RUN "$INSTDIR\MeridianRush.exe"
!define MUI_FINISHPAGE_NOREBOOTSUPPORT
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"
!insertmacro MUI_LANGUAGE "Russian"
!insertmacro MUI_LANGUAGE "Turkish"
!insertmacro MUI_LANGUAGE "Turkmen"
!insertmacro MUI_RESERVEFILE_LANGDLL
LangString MISSING ${LANG_ENGLISH} "This file is missing or incomplete:$\r$\n$\r$\n$0$\r$\n$\r$\nPut the Setup program and all MeridianRush-*.bin files into the same folder, then start Setup again."
LangString MISSING ${LANG_RUSSIAN} "Файл отсутствует или скачан не полностью:$\r$\n$\r$\n$0$\r$\n$\r$\nПоложите программу установки и все файлы MeridianRush-*.bin в одну папку и запустите установку снова."
LangString MISSING ${LANG_TURKISH} "Bu dosya yok ya da eksik inmiş:$\r$\n$\r$\n$0$\r$\n$\r$\nKurulum programını ve bütün MeridianRush-*.bin dosyalarını aynı klasöre koyup kurulumu yeniden başlatın."
LangString MISSING ${LANG_TURKMEN} "Bu faýl ýok ýa-da doly ýüklenmedik:$\r$\n$\r$\n$0$\r$\n$\r$\nGurnama programmasyny we ähli MeridianRush-*.bin faýllaryny bir bukja goýuň we gurnamany täzeden başlaň."
LangString NOX64 ${LANG_ENGLISH} "Meridian Rush needs 64-bit Windows 10 or newer."
LangString NOX64 ${LANG_RUSSIAN} "Для Meridian Rush нужна 64-разрядная Windows 10 или новее."
LangString NOX64 ${LANG_TURKISH} "Meridian Rush için 64 bit Windows 10 ya da daha yenisi gerekir."
LangString NOX64 ${LANG_TURKMEN} "Meridian Rush üçin 64 bitli Windows 10 ýa-da has täzesi gerek."
LangString NOSPACE ${LANG_ENGLISH} "There is not enough free space on this drive."
LangString NOSPACE ${LANG_RUSSIAN} "На этом диске недостаточно свободного места."
LangString NOSPACE ${LANG_TURKISH} "Bu sürücüde yeterli boş alan yok."
LangString NOSPACE ${LANG_TURKMEN} "Bu diskde ýeterlik boş ýer ýok."
LangString COPYING ${LANG_ENGLISH} "Copying game data"
LangString COPYING ${LANG_RUSSIAN} "Копирование данных игры"
LangString COPYING ${LANG_TURKISH} "Oyun verileri kopyalanıyor"
LangString COPYING ${LANG_TURKMEN} "Oýun maglumatlary göçürilýär"
LangString RUNNING ${LANG_ENGLISH} "Meridian Rush is still running. Close the game first."
LangString RUNNING ${LANG_RUSSIAN} "Meridian Rush запущена. Сначала закройте игру."
LangString RUNNING ${LANG_TURKISH} "Meridian Rush hâlâ açık. Önce oyunu kapatın."
LangString RUNNING ${LANG_TURKMEN} "Meridian Rush entek açyk. Ilki oýny ýapyň."
LangString DAMAGED ${LANG_ENGLISH} "The game data is damaged. Please download the setup files again."
LangString DAMAGED ${LANG_RUSSIAN} "Данные игры повреждены. Скачайте файлы установки ещё раз."
LangString DAMAGED ${LANG_TURKISH} "Oyun verileri bozuk. Lütfen kurulum dosyalarını yeniden indirin."
LangString DAMAGED ${LANG_TURKMEN} "Oýun maglumatlary zaýalanan. Gurnama faýllaryny täzeden ýükläň."
Var Bar
Function .onInit
  !insertmacro MUI_LANGDLL_DISPLAY
  ${IfNot} ${RunningX64}
  ${OrIfNot} ${AtLeastWin10}
    MessageBox MB_ICONSTOP|MB_OK "$(NOX64)"
    Quit
  ${EndIf}
  mrz::check "$EXEPATH" "${SIZES}"
  Pop $0
  ${If} $0 != "ok"
    MessageBox MB_ICONEXCLAMATION|MB_OK "$(MISSING)"
    Quit
  ${EndIf}
FunctionEnd
Section "Meridian Rush" SEC
  SectionIn RO
  AddSize ${KB_ALL}
  SetOutPath "$INSTDIR"
  SetOverwrite on
  ClearErrors
  ${If} ${FileExists} "$INSTDIR\MeridianRush.exe"
    FileOpen $1 "$INSTDIR\MeridianRush.exe" a
    ${If} ${Errors}
      MessageBox MB_ICONEXCLAMATION|MB_OK "$(RUNNING)"
      Abort
    ${EndIf}
    FileClose $1
  ${EndIf}
  ; packs of an older version of the game must not be mixed with the new ones
  Delete "$INSTDIR\data*.pck"
  Delete "$INSTDIR\MeridianRush_update.pck"
  SetDetailsPrint both
  File "icon.ico"
  FindWindow $Bar "#32770" "" $HWNDPARENT
  GetDlgItem $Bar $Bar 1004
  SendMessage $Bar 0x406 0 30000
  DetailPrint "$(COPYING)"
  mrz::unpack "$EXEPATH" "$INSTDIR" $Bar
  Pop $0
  ${If} $0 != "ok"
    ${If} $0 == "disk"
      MessageBox MB_ICONSTOP|MB_OK "$(NOSPACE)"
    ${Else}
      MessageBox MB_ICONSTOP|MB_OK "$(DAMAGED)"
    ${EndIf}
    Delete "$INSTDIR\MeridianRush.pck"
    Delete "$INSTDIR\MeridianRush.exe"
    Abort
  ${EndIf}
  CreateDirectory "$SMPROGRAMS\Meridian Rush"
  CreateShortcut "$SMPROGRAMS\Meridian Rush\Meridian Rush.lnk" "$INSTDIR\MeridianRush.exe" "" "$INSTDIR\icon.ico"
  CreateShortcut "$DESKTOP\Meridian Rush.lnk" "$INSTDIR\MeridianRush.exe" "" "$INSTDIR\icon.ico"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  CreateShortcut "$SMPROGRAMS\Meridian Rush\Uninstall.lnk" "$INSTDIR\Uninstall.exe"
  WriteRegStr HKCU "Software\Meridian\Meridian Rush" "Dir" "$INSTDIR"
  !define UK "Software\Microsoft\Windows\CurrentVersion\Uninstall\MeridianRush"
  WriteRegStr HKCU "${UK}" "DisplayName" "Meridian Rush"
  WriteRegStr HKCU "${UK}" "DisplayVersion" "${VER}"
  WriteRegStr HKCU "${UK}" "Publisher" "Meridian"
  WriteRegStr HKCU "${UK}" "DisplayIcon" "$INSTDIR\icon.ico"
  WriteRegStr HKCU "${UK}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${UK}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
  WriteRegDWORD HKCU "${UK}" "EstimatedSize" ${KB_ALL}
  WriteRegDWORD HKCU "${UK}" "NoModify" 1
  WriteRegDWORD HKCU "${UK}" "NoRepair" 1
  SendMessage $Bar 0x402 30000 0
SectionEnd
Function un.onInit
  !insertmacro MUI_UNGETLANGUAGE
FunctionEnd
Section "Uninstall"
  Delete "$INSTDIR\MeridianRush.exe"
  Delete "$INSTDIR\MeridianRush.pck"
  Delete "$INSTDIR\data*.pck"
  Delete "$INSTDIR\icon.ico"
  Delete "$INSTDIR\Uninstall.exe"
  RMDir "$INSTDIR"
  Delete "$DESKTOP\Meridian Rush.lnk"
  Delete "$SMPROGRAMS\Meridian Rush\*.lnk"
  RMDir "$SMPROGRAMS\Meridian Rush"
  DeleteRegKey HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\MeridianRush"
  DeleteRegKey HKCU "Software\Meridian\Meridian Rush"
SectionEnd
