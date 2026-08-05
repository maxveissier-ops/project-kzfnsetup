; setup_kzfn.nsi
; NSIS installer script for KZFN Launcher
; Downloads the payload from the provided URL and runs it

Name "KZFN Launcher Setup"
OutFile "KZFN-Setup.exe"
InstallDir "$PROGRAMFILES\\KZFN"
RequestExecutionLevel admin

!include "MUI2.nsh"

!define DOWNLOAD_URL "https://api-v1-launcher-service-prod.erafn.dev/api/launcher/download/v3"
!define PAYLOAD_NAME "kzfn_payload.exe"

; Modern UI
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_LICENSE ""
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH

!insertmacro MUI_LANGUAGE "French"

Section "Install"
  SetOutPath "$INSTDIR"
  ; Ensure directory exists
  CreateDirectory "$INSTDIR"

  DetailPrint "Téléchargement du paquet depuis ${DOWNLOAD_URL}..."

  ; Download the payload using Inetc (inetc::get). Requires inetc plugin.
  ; Fallback to NSISdl if Inetc is not available.
  ClearErrors
  ; Try Inetc
  System::Call 'kernel32::GetModuleHandle(t) i ("inetc")'
  Pop $R0
  StrCmp $R0 0 +3
    ; inetc found
    inetc::get /caption "Téléchargement KZFN" /popup "${DOWNLOAD_URL}" "$INSTDIR\\${PAYLOAD_NAME}"
    Pop $R1
    StrCmp $R1 "OK" 0 +4
      DetailPrint "Téléchargement réussi : $INSTDIR\\${PAYLOAD_NAME}"
      Goto download_done
    DetailPrint "Erreur de téléchargement (inetc) : $R1"

  ; Fallback: try NSISdl::download
  DetailPrint "Tentative de téléchargement avec NSISdl..."
  NSISdl::download "${DOWNLOAD_URL}" "$INSTDIR\\${PAYLOAD_NAME}"
  Pop $R2
  StrCmp $R2 "OK" 0 +3
    DetailPrint "Téléchargement réussi (NSISdl) : $INSTDIR\\${PAYLOAD_NAME}"
    Goto download_done
  DetailPrint "Erreur de téléchargement (NSISdl) : $R2"

  ; If we get here, both methods failed
  MessageBox MB_ICONEXCLAMATION|MB_OK "Impossible de télécharger le paquet depuis:\n${DOWNLOAD_URL}\nVérifiez votre connexion réseau et réessayez."
  Abort

  download_done:

  ; Make payload executable and run it
  ; If the payload is an installer exe, execute it and wait
  DetailPrint "Exécution du package d'installation..."
  ExecWait '"$INSTDIR\\${PAYLOAD_NAME}"'

  ; Create Start Menu and Desktop shortcuts pointing to the installed payload
  CreateDirectory "$SMPROGRAMS\\KZFN"
  CreateShortCut "$SMPROGRAMS\\KZFN\\KZFN.lnk" "$INSTDIR\\${PAYLOAD_NAME}" "" "$INSTDIR\\${PAYLOAD_NAME}"
  CreateShortCut "$DESKTOP\\KZFN.lnk" "$INSTDIR\\${PAYLOAD_NAME}" "" "$INSTDIR\\${PAYLOAD_NAME}"

  DetailPrint "Installation terminée."
SectionEnd

Section "Uninstall"
  Delete "$SMPROGRAMS\\KZFN\\KZFN.lnk"
  Delete "$DESKTOP\\KZFN.lnk"
  RMDir "$SMPROGRAMS\\KZFN"
  ; Optionally remove installed files (payload)
  Delete "$INSTDIR\\${PAYLOAD_NAME}"
  RMDir "$INSTDIR"
SectionEnd
