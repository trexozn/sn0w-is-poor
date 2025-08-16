#NoTrayIcon
#Persistent
#SingleInstance Force
CoordMode, Pixel, Window
CoordMode, Mouse, Window
#Include %A_ScriptDir%\helpers.ahk

SendMode, Event

if (A_Args.Length() >= 1) {
    digspeed := A_Args[1]
} else {
    digspeed := 123
}

; === MAIN HERE ===
Send, {w up}{a up}{s up}{d up}{LButton up}
HotbarMove()
Send, {d down}
Sleep, 900
Send, {d up}
Sleep, 30
Send, {s down}
Sleep, 3300
Send, {s up}
Sleep, 30
Send, {a down}
Sleep, 600
Send, {a up}
Sleep, 30
Send, {e down}
Sleep, 100
Send, {e up}
Sleep, 100
Send, {w}
Sleep, 100
FortuneDeltaTP()
Sleep, 50
Click
Sleep, 50
HotbarMove()
Sleep, 250
Send, {1}
Sleep, 30
Send, {d down}
Sleep, 1500
Send, {d up}
Sleep, 100
Send, {s down}
Sleep, 800
Send, {s up}
Sleep, 30
Send, {Right down}
Sleep, 600
Send, {Right up}

; ===============

ExitApp  ; terminate script5 cleanly


