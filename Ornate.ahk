#SingleInstance, Force
; double click this script starts Controller.ahk (actual macro)
#Include %A_ScriptDir%\Modules\CurrentVersion.ahk

CheckForUpdate()

Run, %A_ScriptDir%\Modules\Controller.ahk
Return

; #############################################
; ##                HOTKEYS                  ##
; #############################################

F8::
    DetectHiddenWindows, On


    ; set the to find windows that contains this text
    SetTitleMatchMode, 2

    ; all scripts to be closed
    scriptsToClose := ["Controller.ahk", "main.ahk", "Script1.ahk", "Script2.ahk", "Script3.ahk", "Script4.ahk", "Script5.ahk", "Script6.ahk", "Script7.ahk", "Script8.ahk", "Script9.ahk", "Script10.ahk", "Script11.ahk"]
    
for index, scriptName in scriptsToClose
    {
        ;
        WinKill, %scriptName%
-
    }

    Send, {w up}{a up}{s up}{d up}{LButton up}
    ; half a sec to ensure it has a peaceful death
    Sleep, 500

    ; Relaunch Controller.ahk
    Run, %A_ScriptDir%\Modules\Controller.ahk
Return

