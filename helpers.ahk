#Persistent
#SingleInstance Force
SetWorkingDir %A_ScriptDir%
#InstallKeybdHook
#UseHook
#MaxThreadsPerHotkey 2
#MaxThreads 255
#HotkeyInterval 100
#MaxHotkeysPerInterval 200
#HotkeyModifierTimeout 1000

global DEFAULT_MOUSE_SPEED := 3

global yOffsets
global xOffsets
yOffsets := {}
xOffsets := {}

yOffsets["1050_96"]  := -0.002  ; 1680p @100% 
yOffsets["953_96"]  := -0.005   ; 1856p @100%
yOffsets["1080_96"]  := 0.000   ; 1080p @100%
yOffsets["1080_120"] := -0.005  ; 1080p @125%
yOffsets["1440_96"]  := 0.010   ; 1440p @100%
yOffsets["1440_120"]  := 0.000   ; 1440p @125%

xOffsets["1680_96"]  := -0.002   ; 1856p @100% 

DllCall("SetProcessDPIAware")
CoordMode, Mouse, Screen
CoordMode, Pixel, Screen

GetClientArea(hwnd, ByRef x, ByRef y, ByRef w, ByRef h) {
    VarSetCapacity(r, 16, 0)
    DllCall("GetClientRect",  "Ptr", hwnd, "Ptr", &r)
    left   := NumGet(r, 0, "Int")
    top    := NumGet(r, 4, "Int")
    right  := NumGet(r, 8, "Int")
    bottom := NumGet(r, 12, "Int")
    w := right - left,  h := bottom - top
    DllCall("ClientToScreen", "Ptr", hwnd, "IntP", left, "IntP", top)
    x := left, y := top
}

getGameWinID() {
    WinGet, pid, PID, ahk_exe RobloxPlayerBeta.exe
    return pid ? WinExist("ahk_pid " pid) : 0
}

SafeMoveRelative(xRatio, yRatio, speed := "") {
    yRatio += GetYAdjust()
    xRatio += GetXAdjust()
    hwnd := getGameWinID()
    if !hwnd
        return
    GetClientArea(hwnd, cx, cy, cw, ch)
    moveX := cx + Round(xRatio * cw)
    moveY := cy + Round(yRatio * ch)
    if (speed = "")
        speed := DEFAULT_MOUSE_SPEED

    MouseMove, %moveX%, %moveY%, %speed%
}

SafeClickRelative(xRatio, yRatio) {
	yRatio += GetYAdjust()
	xRatio += GetXAdjust()
    hwnd := getGameWinID()
    if !hwnd
        return
    GetClientArea(hwnd, cx, cy, cw, ch)
    clickX := cx + Round(xRatio * cw)
    clickY := cy + Round(yRatio * ch)
    Click, clickX, clickY
}

getMouseCoord(axis) {
    hwnd := getGameWinID()
    if (!hwnd)
        return 0
    GetClientArea(hwnd, cx, cy, cw, ch)
    MouseGetPos, mX, mY
    relX := (mX - cx) / cw
    relY := (mY - cy) / ch
    if (axis = "y")
        relY += GetYAdjust()
	if (axis = "x")
        relX += GetXAdjust()
    return (axis = "x") ? relX : relY
}

getPixelColorRelative(xRatio, yRatio) {
    yRatio += GetYAdjust()
	xRatio += GetXAdjust()

    hwnd := getGameWinID()
    if (!hwnd)
        return ""
    GetClientArea(hwnd, cx, cy, cw, ch)
    px := cx + Round(xRatio * cw)
    py := cy + Round(yRatio * ch)
    PixelGetColor, clr, px, py, RGB
    return clr+0
}

IsPixelColorCloseArea(xRatio, yRatio, targetColor, tolHex := 0x050505, radiusRatio := 0.003) {
    ; clamp helper
    clamp := Func("ClampRatio")
    ; build our 3‐point offsets
    offsets := [ -radiusRatio, 0, radiusRatio ]

    for _, dx in offsets {
        for _, dy in offsets {
            xi := clamp.Call(xRatio + dx)
            yi := clamp.Call(yRatio + dy)
            clr := getPixelColorRelative(xi, yi)
            if Abs(clr - targetColor) <= tolHex
                return true
        }
    }
    return false
}

ClampRatio(val) {
    return (val < 0) ? 0
         : (val > 1) ? 1
         : val
}

IsPixelColorClose(xRatio, yRatio, targetColor, tol := 5) {
    clr := getPixelColorRelative(xRatio, yRatio)

    r1 := (clr >> 16) & 0xFF
    g1 := (clr >>  8) & 0xFF
    b1 :=  clr        & 0xFF

    r2 := (targetColor >> 16) & 0xFF
    g2 := (targetColor >>  8) & 0xFF
    b2 :=  targetColor       & 0xFF

    return ( Abs(r1 - r2) <= tol
          && Abs(g1 - g2) <= tol
          && Abs(b1 - b2) <= tol )
}

GetYAdjust() {
    global yOffsets
    key := A_ScreenHeight "_" A_ScreenDPI
    return yOffsets.HasKey(key) ? yOffsets[key] : 0.0
}

GetXAdjust() {
    global xOffsets
    key := A_ScreenWidth "_" A_ScreenDPI
    return xOffsets.HasKey(key) ? xOffsets[key] : 0.0
}

LeftOfPan() {
    depX := 0.378
    depY := 0.800
    if (A_ScreenWidth = 1680 && A_ScreenDPI = 96) {
        depX += 0.002
    }
	if ( A_ScreenHeight = 768 && A_ScreenDPI = 96 ) {
		depY -= 0.015
	}
	clr := getPixelColorRelative(depX, depY)
    return IsPixelColorClose(depX, depY, 0x8C8C8C, 5)
}

RightOfPan() {
	depX := 0.624
	depY := 0.800
		if ( A_ScreenHeight = 768 && A_ScreenDPI = 96 )
			depY -= 0.015
		
		if ( A_ScreenHeight = 768 && A_ScreenDPI = 96 )
		    target := 0xE5D066
		else
			target := 0xECD769
		
	return IsPixelColorCloseArea(depX, depY, target, 0x050505, 0.006)
}

CenterOfP() {
	depX := 0.489
    depY := 0.898
    if ( A_ScreenWidth = 1680 && A_ScreenDPI = 96 ) {
        depX += 0.002
    }
    if ( A_ScreenHeight = 768 && A_ScreenDPI = 96 ) {
        depY -= 0.019
    }
	clr := getPixelColorRelative(depX, depY)
    return IsPixelColorCloseArea(depX, depY, 0xFFFFFF, 0x000000, 0.001)
}

CenterOfT() {
	depX := 0.549
	depY := 0.893
	if ( A_ScreenWidth = 1856 && A_ScreenDPI = 96 ) {
		depX -= 0.005
	}
	if ( A_ScreenWidth = 1366 && A_ScreenDPI = 96 ) {
		depX -= 0.00145
	}
	if ( A_ScreenHeight = 768 && A_ScreenDPI = 96 ) {
		depY -= 0.019
	}
	clr := getPixelColorRelative(depX, depY)
	return IsPixelColorCloseArea(depX, depY, 0xFFFFFF, 0x000000, 0.003)
}

MerchantM1() {
	depX := 0.850
	depY := 0.650
	if (A_ScreenHeight = 768 && A_ScreenDPI = 96) {
			depY += 0.04
		}
	SafeMoveRelative(depX, depY)
}

MerchantM2() {
	depX := 0.780
	depY := 0.420
		if (A_ScreenWidth = 1366 && A_ScreenDPI = 96) {
			depX -= 0.055
		}
	SafeMoveRelative(depX, depY)
}

InvSearchBar() {
	depX := 0.615
	depY := 0.660
	if (A_ScreenHeight = 1050 && A_ScreenDPI = 96) {
		depY -= 0.01
	}
	if (A_ScreenHeight = 768 && A_ScreenDPI = 96) {
			depY -= 0.15
	}
	if (A_ScreenWidth = 1680 && A_ScreenDPI = 96) {
		depX += 0.02
	}
	if (A_ScreenWidth = 1366 && A_ScreenDPI = 96) {
			depX += 0.045
	}
	SafeMoveRelative(depX, depY)
}

InvTotemClick() {
	depX := 0.350
	depY := 0.715
	if (A_ScreenHeight = 1050 && A_ScreenDPI = 96) {
		depY -= 0.01
	}
	if (A_ScreenWidth = 1680 && A_ScreenDPI = 96) {
		depX -= 0.025
	}
	if (A_ScreenHeight = 768 && A_ScreenDPI = 96) {
			depY -= 0.125
	}
	if (A_ScreenWidth = 1366 && A_ScreenDPI = 96) {
			depX -= 0.065
	}
	SafeMoveRelative(depX, depY)
}

HotbarMove() {
	depX := 0.305
	depY := 0.985
		if (A_ScreenWidth = 1680 && A_ScreenDPI = 96) {
			depX -= 0.02
		}
		if (A_ScreenHeight = 1050 && A_ScreenDPI = 96) {
			depY -= 0.00
		}
		if (A_ScreenWidth = 1366 && A_ScreenDPI = 96) {
			depX -= 0.06
		}
		if (A_ScreenHeight = 768 && A_ScreenDPI = 96) {
			depY -= 0.01
		}
    SafeMoveRelative(depX, depY)
}

FortuneTP() { ; Script 3
	depX := 0.5
	depY := 0.34
		if (A_ScreenHeight = 768 && A_ScreenDPI = 96) {
			depY += 0.035
		}
	SafeMoveRelative(depX, depY)
}

SunsetBeachTP() { ; Script 4
	depX := 0.5
	depY := 0.44
		if (A_ScreenHeight = 768 && A_ScreenDPI = 96) {
			depY += 0.035
		}
	SafeMoveRelative(depX, depY)
}

FortuneDeltaTP() { ; Script 5
	depX := 0.5
	depY := 0.49
		if (A_ScreenHeight = 768 && A_ScreenDPI = 96) {
			depY += 0.035
		}
	SafeMoveRelative(depX, depY)
}

CrystalCavernTP() { ; Script 6
	depX := 0.5
	depY := 0.39
		if (A_ScreenHeight = 768 && A_ScreenDPI = 96) {
			depY += 0.035
		}
	SafeMoveRelative(depX, depY)
}

AzuraliteOasisTP() { ; Script 7
	depX := 0.5
	depY := 0.39
		if (A_ScreenHeight = 768 && A_ScreenDPI = 96) {
			depY += 0.035
		}
	SafeMoveRelative(depX, depY)
}

VolcanicSandsTP() { ; Script 8
	depX := 0.5
	depY := 0.54
		if (A_ScreenHeight = 768 && A_ScreenDPI = 96) {
			depY += 0.035
		}
	SafeMoveRelative(depX, depY)
}

WindsweptBeachTP() { ; Script 9
	depX := 0.5
	depY := 0.59
		if (A_ScreenHeight = 768 && A_ScreenDPI = 96) {
			depY += 0.035
		}
	SafeMoveRelative(depX, depY)
}

TheMagmaFurnaceTP() { ; Script 10
	depX := 0.5
	depY := 0.64
		if (A_ScreenHeight = 768 && A_ScreenDPI = 96) {
			depY += 0.035
		}
	SafeMoveRelative(depX, depY)
}

InfernalHeartTP() { ; Script 11
	depX := 0.5
	depY := 0.64
		if (A_ScreenHeight = 768 && A_ScreenDPI = 96) {
			depY += 0.035
		}
	SafeMoveRelative(depX, depY)
}

GoToFilter() {
	depX := 0.285
	depY := 0.685
		if (A_ScreenWidth = 1680 && A_ScreenDPI = 96) {
			depX -= 0.03
		}
		if (A_ScreenHeight = 1050 && A_ScreenDPI = 96) {
			depY -= 0.01
		}
    Sleep 100
	Loop 3 {
		SafeMoveRelative(depX, depY)
		Sleep 10
		Click
		SafeMoveRelative(depX, depY)
		Sleep 10
		Click
		SafeMoveRelative(depX, depY)
		Sleep 10
		Click
	}
}

GoToInventory() {
    Sleep 100
    SafeMoveRelative(0.5, 0.8)
    Sleep 30
    SafeMoveRelative(0.501, 0.801)
    Sleep 30
    SafeMoveRelative(0.5, 0.8)
    Sleep 30
}

DoubleCheckPanEmpty() {
	Click, down
	Sleep 2000
	Click, up
}