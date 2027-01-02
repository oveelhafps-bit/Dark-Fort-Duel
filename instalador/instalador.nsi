; Instalador do Dark Fort Duel para Windows. Montado no GitHub: makensis -DVERSAO=12 -DJOGO=pasta -DSAIDA=arquivo.exe instalador.nsi
; Instala só para quem está usando o PC, por isso não pede senha de administrador.
Unicode true
!include "MUI2.nsh"

Name "Dark Fort Duel"
OutFile "${SAIDA}"
InstallDir "$LOCALAPPDATA\Programs\Dark Fort Duel"
InstallDirRegKey HKCU "Software\Dark Fort Duel" "Pasta"
RequestExecutionLevel user
SetCompressor /SOLID lzma
BrandingText "Dark Fort Duel 0.${VERSAO}"

VIProductVersion "0.${VERSAO}.0.0"
VIAddVersionKey "ProductName" "Dark Fort Duel"
VIAddVersionKey "FileDescription" "Instalador do Dark Fort Duel"
VIAddVersionKey "FileVersion" "0.${VERSAO}"
VIAddVersionKey "LegalCopyright" "Dark Fort Duel"

!define MUI_ICON "icone.ico"
!define MUI_UNICON "icone.ico"
!define MUI_HEADERIMAGE
!define MUI_HEADERIMAGE_BITMAP "topo.bmp"
!define MUI_HEADERIMAGE_RIGHT
!define MUI_WELCOMEFINISHPAGE_BITMAP "lado.bmp"
!define MUI_WELCOMEPAGE_TITLE "Dark Fort Duel"
!define MUI_WELCOMEPAGE_TEXT "Vou instalar o jogo neste computador. Leva menos de um minuto.$\r$\n$\r$\nDepois é só entrar com a mesma conta do celular: seu progresso vem junto.$\r$\n$\r$\nClique em Próximo para continuar."
!define MUI_FINISHPAGE_RUN "$INSTDIR\DarkFortDuel.exe"
!define MUI_FINISHPAGE_RUN_TEXT "Jogar agora"

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "PortugueseBR"

!define CHAVE "Software\Microsoft\Windows\CurrentVersion\Uninstall\DarkFortDuel"

Section "Jogo"
  SetOutPath "$INSTDIR"
  ; Com o jogo aberto o Windows não deixa trocar o arquivo
  tenta:
  ClearErrors
  IfFileExists "$INSTDIR\DarkFortDuel.exe" 0 livre
  Delete "$INSTDIR\DarkFortDuel.exe"
  IfErrors 0 livre
  MessageBox MB_RETRYCANCEL|MB_ICONEXCLAMATION "O Dark Fort Duel está aberto. Feche o jogo e clique em Repetir." /SD IDCANCEL IDRETRY tenta
  Abort
  livre:
  File "${JOGO}/DarkFortDuel.exe"
  File "${JOGO}/DarkFortDuel.pck"
  WriteUninstaller "$INSTDIR\Desinstalar.exe"
  CreateShortcut "$DESKTOP\Dark Fort Duel.lnk" "$INSTDIR\DarkFortDuel.exe"
  CreateShortcut "$SMPROGRAMS\Dark Fort Duel.lnk" "$INSTDIR\DarkFortDuel.exe"
  WriteRegStr HKCU "Software\Dark Fort Duel" "Pasta" "$INSTDIR"
  WriteRegStr HKCU "${CHAVE}" "DisplayName" "Dark Fort Duel"
  WriteRegStr HKCU "${CHAVE}" "DisplayVersion" "0.${VERSAO}"
  WriteRegStr HKCU "${CHAVE}" "DisplayIcon" "$INSTDIR\DarkFortDuel.exe"
  WriteRegStr HKCU "${CHAVE}" "Publisher" "Dark Fort Duel"
  WriteRegStr HKCU "${CHAVE}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${CHAVE}" "UninstallString" '"$INSTDIR\Desinstalar.exe"'
  WriteRegStr HKCU "${CHAVE}" "QuietUninstallString" '"$INSTDIR\Desinstalar.exe" /S'
  WriteRegDWORD HKCU "${CHAVE}" "NoModify" 1
  WriteRegDWORD HKCU "${CHAVE}" "NoRepair" 1
  SectionGetSize 0 $0
  WriteRegDWORD HKCU "${CHAVE}" "EstimatedSize" $0
SectionEnd

; Tira só o que foi instalado. O progresso (em AppData\Roaming\Godot) fica, para quem instalar de novo.
Section "Uninstall"
  Delete "$INSTDIR\DarkFortDuel.exe"
  Delete "$INSTDIR\DarkFortDuel.pck"
  ; Sobras da atualização por dentro do jogo (jogo/atualiza.gd)
  Delete "$INSTDIR\novo\DarkFortDuel.exe"
  Delete "$INSTDIR\novo\DarkFortDuel.pck"
  RMDir "$INSTDIR\novo"
  Delete "$INSTDIR\novo2\DarkFortDuel.exe"
  Delete "$INSTDIR\novo2\DarkFortDuel.pck"
  RMDir "$INSTDIR\novo2"
  Delete "$INSTDIR\aberto.txt"
  Delete "$INSTDIR\DarkFortDuel.pck.novo"
  Delete "$INSTDIR\Desinstalar.exe"
  RMDir "$INSTDIR"
  Delete "$DESKTOP\Dark Fort Duel.lnk"
  Delete "$SMPROGRAMS\Dark Fort Duel.lnk"
  DeleteRegKey HKCU "${CHAVE}"
  DeleteRegKey HKCU "Software\Dark Fort Duel"
SectionEnd
