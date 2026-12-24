; The Windows installer of Oriel (NSIS 3): made by tools/build_windows_installer.sh.
; It installs for the person who runs it, so it needs no administrator:
; into %LOCALAPPDATA%\Programs\Oriel, or wherever they choose.
;   Oriel-<version>-windows-x64-setup.exe            with its pages
;   Oriel-<version>-windows-x64-setup.exe /S         without a word (/D=C:\some\folder says where; it goes last)
Unicode true
!include "MUI2.nsh"
!include "x64.nsh"
!include "WinVer.nsh"
!include "FileFunc.nsh"

!ifndef VERSION
	!error "makensis -DVERSION=... -DNUMBERS=... -DSOURCE=<the laid-out folder> -DOUT=<file>"
!endif
!define UNINSTALL "Software\Microsoft\Windows\CurrentVersion\Uninstall\Oriel"

Name "Oriel ${VERSION}"
OutFile "${OUT}"
InstallDir "$LOCALAPPDATA\Programs\Oriel"
InstallDirRegKey HKCU "Software\Oriel" "InstallDir"
RequestExecutionLevel user
SetCompressor /SOLID lzma
SetCompressorDictSize 64
ManifestDPIAware true
BrandingText "Oriel ${VERSION}"
VIProductVersion "${NUMBERS}"
VIAddVersionKey "ProductName" "Oriel"
VIAddVersionKey "ProductVersion" "${VERSION}"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "FileDescription" "Oriel ${VERSION} installer"
VIAddVersionKey "CompanyName" "Utopian Academy and the Oriel contributors"
VIAddVersionKey "LegalCopyright" "MIT licence"

!define MUI_ICON "${ICON}"
!define MUI_UNICON "${ICON}"
!define MUI_WELCOMEFINISHPAGE_BITMAP "${SIDE}"
!define MUI_UNWELCOMEFINISHPAGE_BITMAP "${SIDE}"
!define MUI_ABORTWARNING
!define MUI_WELCOMEPAGE_TITLE "Oriel ${VERSION}"
!define MUI_WELCOMEPAGE_TEXT "Free architectural and event visualisation.$\r$\n$\r$\nBlender's render engines (Eevee and Cycles), FFmpeg and everything else it needs are inside: there is nothing else to install, and no administrator is needed.$\r$\n$\r$\nIt takes about ${SIZE_GB} GB."
!define MUI_LICENSEPAGE_TEXT_TOP "Oriel is free software. So is everything that comes with it, each part under its own licence."
!define MUI_LICENSEPAGE_BUTTON "Continue"
!define MUI_LICENSEPAGE_TEXT_BOTTOM "The licences of all parts are in the licences folder."
!define MUI_FINISHPAGE_RUN "$INSTDIR\Oriel.exe"
!define MUI_FINISHPAGE_RUN_TEXT "Start Oriel"
!define MUI_FINISHPAGE_SHOWREADME ""
!define MUI_FINISHPAGE_SHOWREADME_TEXT "Put a shortcut on the desktop"
!define MUI_FINISHPAGE_SHOWREADME_FUNCTION DesktopShortcut
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_LICENSE "${LICENCE}"
!define MUI_PAGE_CUSTOMFUNCTION_LEAVE OwnFolder
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"

Function .onInit
	${IfNot} ${RunningX64}
		MessageBox MB_ICONSTOP "Oriel needs a 64-bit Windows." /SD IDOK
		Abort
	${EndIf}
	${IfNot} ${AtLeastWin10}
		MessageBox MB_ICONSTOP "Oriel needs Windows 10 or newer." /SD IDOK
		Abort
	${EndIf}
	; (With /S no page asks where; /D= may have said.)
	${If} ${Silent}
		Call OwnFolder
	${EndIf}
FunctionEnd

; Oriel's folder is Oriel's alone, because uninstalling takes whole folders away
; (docs, tools, engine...): in a folder that holds something else already, it goes
; into one of its own inside that. ${MARK} says that a folder is Oriel's.
!define MARK "$INSTDIR\oriel-installed.txt"
Function OwnFolder
	${IfNot} ${FileExists} "${MARK}"
		${DirState} "$INSTDIR" $0
		${If} $0 = 1
			StrCpy $INSTDIR "$INSTDIR\Oriel"
		${EndIf}
	${EndIf}
FunctionEnd

Function DesktopShortcut
	CreateShortcut "$DESKTOP\Oriel.lnk" "$INSTDIR\Oriel.exe"
FunctionEnd

; What the installer put there, and nothing else: projects, the library and the settings are elsewhere.
!macro TakeAway UN
Function ${UN}TakeAway
	${If} ${FileExists} "${MARK}"
		RMDir /r "$INSTDIR\engine"
		RMDir /r "$INSTDIR\tools"
		RMDir /r "$INSTDIR\docs"
		RMDir /r "$INSTDIR\demos"
		RMDir /r "$INSTDIR\licences"
	${EndIf}
	Delete "$INSTDIR\Oriel.exe"
	Delete "$INSTDIR\Oriel.console.exe"
	Delete "$INSTDIR\Oriel.pck"
FunctionEnd
!macroend
!insertmacro TakeAway ""
!insertmacro TakeAway "un."

Section "Oriel"
	SectionIn RO
	; An Oriel that is there already makes way first, so nothing of it is left among the new files.
	; (While it is running its files cannot be replaced: it has to be closed.)
	again:
	ClearErrors
	${If} ${FileExists} "$INSTDIR\Oriel.exe"
		Delete "$INSTDIR\Oriel.exe"
		${If} ${Errors}
			MessageBox MB_RETRYCANCEL|MB_ICONEXCLAMATION "Oriel is running. Close it, then try again." /SD IDCANCEL IDRETRY again
			Abort "Oriel is running."
		${EndIf}
		DetailPrint "Taking the earlier version away..."
		Call TakeAway
	${EndIf}
	SetOutPath "$INSTDIR"
	FileOpen $0 "${MARK}" w
	FileWrite $0 "Oriel ${VERSION} was installed into this folder. Keep nothing of your own in it: uninstalling Oriel takes its folders away.$\r$\n"
	FileClose $0
	File /r "${SOURCE}/*"
	WriteUninstaller "$INSTDIR\Uninstall.exe"
	CreateShortcut "$SMPROGRAMS\Oriel.lnk" "$INSTDIR\Oriel.exe"
	WriteRegStr HKCU "Software\Oriel" "InstallDir" "$INSTDIR"
	WriteRegStr HKCU "${UNINSTALL}" "DisplayName" "Oriel"
	WriteRegStr HKCU "${UNINSTALL}" "DisplayVersion" "${VERSION}"
	WriteRegStr HKCU "${UNINSTALL}" "Publisher" "Utopian Academy and the Oriel contributors"
	WriteRegStr HKCU "${UNINSTALL}" "DisplayIcon" "$INSTDIR\Oriel.exe"
	WriteRegStr HKCU "${UNINSTALL}" "InstallLocation" "$INSTDIR"
	WriteRegStr HKCU "${UNINSTALL}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
	WriteRegStr HKCU "${UNINSTALL}" "QuietUninstallString" '"$INSTDIR\Uninstall.exe" /S'
	WriteRegStr HKCU "${UNINSTALL}" "URLInfoAbout" "https://github.com/asrivastava-curatorial-ws/Genesis"
	WriteRegDWORD HKCU "${UNINSTALL}" "NoModify" 1
	WriteRegDWORD HKCU "${UNINSTALL}" "NoRepair" 1
	WriteRegDWORD HKCU "${UNINSTALL}" "EstimatedSize" ${SIZE_KB}
SectionEnd

Section "Uninstall"
	ClearErrors
	Delete "$INSTDIR\Oriel.exe"
	${If} ${Errors}
	${AndIf} ${FileExists} "$INSTDIR\Oriel.exe"
		MessageBox MB_ICONEXCLAMATION "Oriel is running. Close it, then uninstall again." /SD IDOK
		Abort
	${EndIf}
	Call un.TakeAway
	Delete "${MARK}"
	Delete "$INSTDIR\Uninstall.exe"
	RMDir "$INSTDIR"
	Delete "$SMPROGRAMS\Oriel.lnk"
	Delete "$DESKTOP\Oriel.lnk"
	DeleteRegKey HKCU "${UNINSTALL}"
	DeleteRegKey HKCU "Software\Oriel"
	DetailPrint "Your projects, your library and your settings (in %APPDATA%\Oriel) are still there."
SectionEnd
