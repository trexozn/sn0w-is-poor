; Ornate Macro (discord.gg/kuUQRM6haQ)
; Please do not steal our code
; Copyright ©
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
#Include %A_ScriptDir%\helpers.ahk
#Include %A_ScriptDir%\CurrentVersion.ahk

SendMode, Event

; === Globals ===
global TooltipMap := {}
global settingsFile := A_ScriptDir . "\OrnateMacro_Settings.ini"
if !FileExist(settingsFile)
{
    FileAppend,, %settingsFile%  ; Create empty ini if it doesn't exist
}
global running := false
global paused := false
global mainStopped := true
global EnableInstantSell := 0

; Delays
global DigspeedInput := 123
global ResetDelay := 13
global MerchantDelay := 5
global baseHoldTime := 570
global holdTime := baseHoldTime
global DiggingFallbackDelay := 17
global PanningFallbackDelay := 17

; Buff Counters & Timers
global luckTotemsRemaining := 0
global strengthTotemsRemaining := 0
global merchantsPotionsRemaining := 0
global autoSellCounter := 0
global lastLuckTotemPlacementTime := 0
global lastStrengthTotemPlacementTime := 0
global totemCooldown := 32 * 60 * 1000 ; Set totem cooldown to 32 minutes
global nextMerchantPotionTime := 0

; PIDs
global runningScriptPID := 0
global mainAhkPID := 0
global runningScriptPIDs := []

; Image & Auto-Sell Logic
global fullImage := "pan_full.png"
global emptyImage := "pan_empty.png"
global panEmptyLImage := "pan_empty_L.png"
global panEmptyStartTime := 0
global sellCycleCausedReset := false

; === Globals for Timed Area Rotation ===
global areaEnabled1, areaEnabled2, areaEnabled3
global areaSelection1, areaSelection2, areaSelection3
global activeAreaSelection1, activeAreaSelection2, activeAreaSelection3 ; State-tracking variables
global areaPausedTime1 := 0, areaPausedTime2 := 0, areaPausedTime3 := 0
global totalEnabledAreas := 0
global currentAreaIndex := 1
global currentAreaStartTime := 0
global hasSwitchedToIH := false
global previousIHRange := "uninitialized" ; *** NEW: For IHD logic

; === Globals for Custom Location State ===
global EnableCustomLocation := 0

; === Script Labels and Colors ===
global scriptLabels := ["RUBBLE CREEK SANDS", "RUBBLE CREEK DEPOSITS", "FORTUNE RIVER", "SUNSET BEACH", "FORTUNE RIVER DELTA", "CRYSTAL CAVERNS", "AZURALITE OASIS", "VOLCANIC SANDS", "WINDSWEPT BEACH", "THE MAGMA FURNACE", "THE INFERNAL HEART"]
global colors := ["C2B280", "89CFF0", "D87093", "FFDAB9", "8DB600", "00FFFF", "00CED1", "B22222", "DEB887", "FF0000", "DC143C"]

; === GUI Setup ===
Gui, +AlwaysOnTop -SysMenu +MinimizeBox +Resize
Gui, Color, 252525
Gui, Font, s10 cE0E0E0, Segoe UI
Gui, Font, s14 Bold
Gui, Add, Text, x15 y15 cffdd00, Ornate Macro V%LOCAL_VERSION%
Gui, Font, s11 Bold
Gui, Add, Tab3, x10 y45 w480 h550 vMainTab, Locations|Buffs|Sell Logic|Delays|Credits

; --- Locations Tab ---
Gui, Tab, Locations
Gui, Font, s10 Norm c00A0E0, Segoe UI
Gui, Add, Text, x20 y80, Configure up to 3 grinding locations and their rotation schedule.
Gui, Add, Text, x20 y100 w460, The macro cycles through enabled slots.
Gui, Add, Text, x20 y120 w460, If only one is enabled, it grinds there indefinitely.
locationList := ""
Loop, % scriptLabels.MaxIndex() {
    label := scriptLabels[A_Index]
    locationList .= label . "|"
}
StringTrimRight, locationList, locationList, 1
Gui, Font, s10 Bold
Gui, Add, GroupBox, x20 y140 w460 h90, Slot 1
Gui, Add, CheckBox, vAreaEnabled1 gUpdateAreaState x35 y165 w120, Enable Slot 1
Gui, Font, s9 Norm
Gui, Add, Text, x35 y200, Location:
Gui, Add, DropDownList, vAreaSelection1 gOnLocationChange x105 y197 w200, %locationList%
Gui, Add, Text, x325 y200, Duration (min):
Gui, Add, Edit, vAreaDuration1 x420 y197 w50 +Number +Center c000000, 60
Gui, Font, s10 Bold
Gui, Add, GroupBox, x20 y240 w460 h90, Slot 2
Gui, Add, CheckBox, vAreaEnabled2 gUpdateAreaState x35 y265 w120, Enable Slot 2
Gui, Font, s9 Norm
Gui, Add, Text, x35 y300, Location:
Gui, Add, DropDownList, vAreaSelection2 gOnLocationChange x105 y297 w200, %locationList%
Gui, Add, Text, x325 y300, Duration (min):
Gui, Add, Edit, vAreaDuration2 x420 y297 w50 +Number +Center c000000, 60
Gui, Font, s10 Bold
Gui, Add, GroupBox, x20 y340 w460 h90, Slot 3
Gui, Add, CheckBox, vAreaEnabled3 gUpdateAreaState x35 y365 w120, Enable Slot 3
Gui, Font, s9 Norm
Gui, Add, Text, x35 y400, Location:
Gui, Add, DropDownList, vAreaSelection3 gOnLocationChange x105 y397 w200, %locationList%
Gui, Add, Text, x325 y400, Duration (min):
Gui, Add, Edit, vAreaDuration3 x420 y397 w50 +Number +Center c000000, 60

; --- Custom Location GUI ---
Gui, Font, s10 Bold
Gui, Add, GroupBox, x20 y440 w460 h100, Custom Location
Gui, Add, CheckBox, x35 y465 w200 h25 vEnableCustomLocation gToggleCustomLocation, Custom-Location Disabled
GuiControl, +c8B0000, EnableCustomLocation
Gui, Font, s9 Norm cAAAAAA
Gui, Add, Text, x35 y500 w430 +Wrap, Custom-Location Farming allows you to farm anywhere you want, but it will neither auto-sell nor get you to your destinations. Fallbacks are also disabled.
; --- Buffs Tab ---
Gui, Tab, Buffs
Gui, Font, s9 Bold
Gui, Add, Text, x250 y85 cFFD700, (Costs 50K coins per potion)
Gui, Add, GroupBox, x30 y100 w440 h120 cAAAAAA, Basic Potions
Gui, Font, s9
Gui, Add, Checkbox, x50 y125 w120 h25 vRenewLuck gToggleRenewLuck c228B22 BackgroundTrans, Basic Luck
Gui, Add, Edit, x180 y125 w45 h25 vLuckPotions gUpdateLuckPotions Disabled c000000 BackgroundWhite +Number, 0
Gui, Add, Text, x235 y125 w210 h25 vLuckDurationText cAAAAAA, You will have 0 hours of Luck.
Gui, Add, Checkbox, x50 y165 w120 h25 vRenewCapacity gToggleRenewCapacity cCD853F BackgroundTrans, Basic Capacity
Gui, Add, Edit, x180 y165 w45 h25 vCapacityPotions gUpdateCapacityPotions Disabled c000000 BackgroundWhite +Number, 0
Gui, Add, Text, x235 y165 w210 h25 vCapacityDurationText cAAAAAA, You will have 0 hours of Capacity.
Gui, Font, s9 Bold
Gui, Add, Text, x240 y225 cFFD700, (Costs 30-20 Shards per potion)
Gui, Add, GroupBox, x30 y240 w440 h120 cAAAAAA, Greater Potions
Gui, Font, s9
Gui, Add, Checkbox, x50 y265 w120 h25 vRenewGreaterLuck gToggleRenewGreaterLuck c32CD32 BackgroundTrans, Greater Luck
Gui, Add, Edit, x180 y265 w45 h25 vGreaterLuckPotions gUpdateGreaterLuckPotions Disabled c000000 BackgroundWhite +Number, 0
Gui, Add, Text, x235 y265 w220 h33 vGreaterLuckDurationText cAAAAAA, You will have 0.00 hours of Greater Luck.
Gui, Add, Checkbox, x50 y305 w120 h25 vRenewGreaterCapacity gToggleRenewGreaterCapacity cFFA500 BackgroundTrans, Greater Capacity
Gui, Add, Edit, x180 y305 w45 h25 vGreaterCapacityPotions gUpdateGreaterCapacityPotions Disabled c000000 BackgroundWhite +Number, 0
Gui, Add, Text, x235 y305 w220 h33 vGreaterCapacityDurationText cAAAAAA, You will have 0.00 hours of Greater Capacity.
Gui, Font, s9 Bold
Gui, Add, Text, x230 y365 cFFD700, (Costs 300-180-200 Shards per item)
Gui, Add, GroupBox, x30 y380 w440 h150 cAAAAAA, Totems & Misc
Gui, Font, s9
Gui, Add, Checkbox, x50 y405 w120 h25 vRenewLuckTotem gToggleRenewLuckTotem c6B8E23 BackgroundTrans, Luck Totems
Gui, Add, Edit, x180 y405 w45 h25 vLuckTotemCount Disabled c000000 BackgroundWhite +Number, 0
Gui, Add, Checkbox, x50 y445 w120 h25 vRenewStrengthTotem gToggleRenewStrengthTotem cFF7F50 BackgroundTrans, Strength Totems
Gui, Add, Edit, x180 y445 w45 h25 vStrengthTotemCount Disabled c000000 BackgroundWhite +Number, 0
Gui, Add, Checkbox, x50 y485 w120 h25 vRenewMerchantsPotion gToggleRenewMerchantsPotion cFFFF00 BackgroundTrans, Merchant's Potion
Gui, Add, Edit, x180 y485 w45 h25 vMerchantsPotionCount Disabled c000000 BackgroundWhite +Number, 0

; --- Sell Logic Tab ---
Gui, Tab, Sell Logic
Gui, Font, s10 Bold
Gui, Add, Checkbox, x40 y92 w220 h25 vEnableAutoSell gToggleAutoSell, Merchant-Auto-Sell Disabled
GuiControl, +c8B0000, EnableAutoSell
Gui, Add, Checkbox, x40 y122 w220 h25 vEnableInstantSell gToggleInstantSell, Instant-Sell-Gamepass Disabled
GuiControl, +c8B0000, EnableInstantSell

; --- Delays Tab ---
Gui, Tab, Delays
Gui, Font, s9 Bold
Gui, Add, GroupBox, x30 y80 w440 h70, Digging Delay
Gui, Font, s9
Gui, Add, Text, x50 y105 cF0F0F0, Dig Speed `% (from stats):
Gui, Add, Edit, vDigspeedInput w100 x210 y102 +Number c000000, %DigspeedInput%

Gui, Font, s9 Bold
Gui, Add, GroupBox, x30 y160 w440 h90, Character Reset Delay
Gui, Font, s9
Gui, Add, Text, x50 y190 cF0F0F0, Delay after character reset (in seconds).
Gui, Add, Text, x50 y210 cFFA500, Recommended: 13
Gui, Add, Edit, vResetDelay w100 x210 y207 +Number c000000, %ResetDelay%

Gui, Font, s9 Bold
Gui, Add, GroupBox, x30 y260 w440 h90, Merchant Sell Delay
Gui, Font, s9
Gui, Add, Text, x50 y290 cF0F0F0, Delay after selling items at the merchant (in seconds).
Gui, Add, Text, x50 y310 cFFA500, Recommended: 5
Gui, Add, Edit, vMerchantDelay w100 x210 y307 +Number c000000, %MerchantDelay%

Gui, Font, s9 Bold
Gui, Add, GroupBox, x30 y360 w440 h90, Digging Fallback Delay
Gui, Font, s9
Gui, Add, Text, x50 y390 cF0F0F0, Time until Digging Fallback triggers (in seconds).
Gui, Add, Text, x50 y410 cFFA500, Recommended: 17
Gui, Add, Edit, vDiggingFallbackDelay w100 x210 y407 +Number c000000, %DiggingFallbackDelay%

Gui, Font, s9 Bold
Gui, Add, GroupBox, x30 y460 w440 h90, Panning Fallback Delay
Gui, Font, s9
Gui, Add, Text, x50 y490 cF0F0F0, Time until Panning Fallback triggers (in seconds).
Gui, Add, Text, x50 y510 cFFA500, Recommended: 17
Gui, Add, Edit, vPanningFallbackDelay w100 x210 y507 +Number c000000, %PanningFallbackDelay%

; --- Credits Tab ---
Gui, Tab, Credits
left_x := 20
right_x := 255
col_w := 227
Gui, Font, s10 Bold cE0E0E0
Gui, Add, GroupBox, x%left_x% y70 w%col_w% h490, Development
Gui, Font, s8 Norm cAAAAAA
Gui, Add, Text, x30 y95 w200, Special Thanks to the developers, staff, and testers!

; --- Start of MODIFIED Development/Staff/Testers Section ---
x_pos_1 := 40
x_pos_2 := 140
y_pos := 145

; --- Developers Section (Golden) ---
Gui, Font, s10 Bold cE5B35E
Gui, Add, Text, x35 y%y_pos%, Developers
y_pos += 25
Gui, Font, s9 Norm cE5B35E ; Golden for developer names
Gui, Add, Text, x%x_pos_1% y%y_pos%, boguscr4cker
Gui, Add, Text, x%x_pos_2% y%y_pos%, loyabbobster
y_pos += 20
Gui, Add, Text, x%x_pos_1% y%y_pos%, coralmao

; --- Staff Section (Blue) ---
y_pos += 40
Gui, Font, s10 Bold cE5B35E
Gui, Add, Text, x35 y%y_pos%, Staff
y_pos += 25
Gui, Font, s9 Norm c0073FF ; Blue for staff names
Gui, Add, Text, x%x_pos_1% y%y_pos%, celx
Gui, Add, Text, x%x_pos_2% y%y_pos%, raven
y_pos += 20
Gui, Add, Text, x%x_pos_1% y%y_pos%, nre_so

; --- Testers Section (Green) ---
y_pos += 40
Gui, Font, s10 Bold cE5B35E
Gui, Add, Text, x35 y%y_pos%, Testers
y_pos += 25
Gui, Font, s9 Norm c2ECC71 ; Green for tester names
Gui, Add, Text, x%x_pos_1% y%y_pos%, nre_siak
Gui, Add, Text, x%x_pos_2% y%y_pos%, catbosforever
y_pos += 20
Gui, Add, Text, x%x_pos_1% y%y_pos%, Vironium
Gui, Add, Text, x%x_pos_2% y%y_pos%, Chickensandwich_1
y_pos += 20
Gui, Add, Text, x%x_pos_1% y%y_pos%, kurol
Gui, Add, Text, x%x_pos_2% y%y_pos%, gewcket
; --- End of MODIFIED Section ---

; --- Supporters GUI Code ---
Gui, Font, s10 Bold cE0E0E0
Gui, Add, GroupBox, x%right_x% y70 w%col_w% h490, Supporters

; --- Start of the supporter list code ---

; Set the initial vertical position for the first name
yPos := 95

; Supporter: bored1gaming
Gui, Font, cFFD700 s10 Bold
Gui, Add, Text, x265 y%yPos% w200, bored1gaming
yPos += 22

; Supporter: pvtcuddles
Gui, Font, cFFD700 s10 Bold
Gui, Add, Text, x265 y%yPos% w200, pvtcuddles
yPos += 22

; Supporter: superbmat
Gui, Font, c0073FF s10 Bold
Gui, Add, Text, x265 y%yPos% w200, superbmat
yPos += 22

; Supporter: xLucciz
Gui, Font, c2ECC71 s10 Bold
Gui, Add, Text, x265 y%yPos% w200, xLucciz
yPos += 22

; Supporter: Catbosforever
Gui, Font, c2ECC71 s10 Bold
Gui, Add, Text, x265 y%yPos% w200, Catbosforever
yPos += 22

; Supporter: nass14_
Gui, Font, c2ECC71 s10 Bold
Gui, Add, Text, x265 y%yPos% w200, nass14_
yPos += 22

; Supporter: highonfudges
Gui, Font, c2ECC71 s10 Bold
Gui, Add, Text, x265 y%yPos% w200, highonfudges
yPos += 22

; Supporter: celx
Gui, Font, c2ECC71 s10 Bold
Gui, Add, Text, x265 y%yPos% w200, celx
yPos += 22

; Supporter: thelolgod
Gui, Font, c2ECC71 s10 Bold
Gui, Add, Text, x265 y%yPos% w200, thelolgod
yPos += 22

; Supporter: thermoa
Gui, Font, c2ECC71 s10 Bold
Gui, Add, Text, x265 y%yPos% w200, thermoa
yPos += 22

; Supporter: Raven
Gui, Font, c2ECC71 s10 Bold
Gui, Add, Text, x265 y%yPos% w200, Raven
yPos += 22

; Supporter: ZAP
Gui, Font, c2ECC71 s10 Bold
Gui, Add, Text, x265 y%yPos% w200, ZAP
yPos += 22

; Supporter: thouy
Gui, Font, c2ECC71 s10 Bold
Gui, Add, Text, x265 y%yPos% w200, thouy
yPos += 22

; Add extra space after the list
yPos += 30 

Gui, Font, s9 Norm cAAAAAA
Gui, Add, Text, x265 y%yPos% w200, Thank you all for your support!

yPos += 20
link := "https://ko-fi.com/ornatemacro"
Gui, Font, c89CFF0 underline ; Light blue, underlined font for the link
Gui, Add, Text, x265 y%yPos% w200 gOpenKoFi, %link%

Gui, Font,

Gui, Font, norm
; --- Bottom Bar ---
Gui, Tab
Gui, Font, s9 c999999
Gui, Add, Text, x20 y595, F6 to Start & Hide Ornate |
Gui, Add, Text, x170 y595, F8 to Stop Ornate
Gui, Add, Button, gSaveChanges x350 y600 w120 h30, Save Changes

LoadSettings()

; --- Run startup GUI updates for Buffs Tab BEFORE showing the GUI ---
GoSub, ToggleRenewLuck
GoSub, ToggleRenewCapacity
GoSub, ToggleRenewGreaterLuck
GoSub, ToggleRenewGreaterCapacity
GoSub, ToggleRenewLuckTotem
GoSub, ToggleRenewStrengthTotem
GoSub, ToggleRenewMerchantsPotion

OnMessage(0x200, "WM_MOUSEMOVE")
Gui, Show, w500 h645, Ornate Macro
return

OpenKoFi:
    Run, %link%
return

WM_MOUSEMOVE() {
    static LastHwnd
    global TooltipMap
    MouseGetPos, , , hwnd
    
    if (hwnd = LastHwnd)
        return
    
    LastHwnd := hwnd
    ToolTip

    GuiControlGet, ctrlVar, Name, %hwnd%
    if (ctrlVar = "")
        return

    if (TooltipMap.HasKey(ctrlVar)) {
        ToolTip, % TooltipMap[ctrlVar]
        SetTimer, RemoveToolTip, -3000
    }
}

CheckStop() {
    global running
    if (!running) {
        throw "MacroStopped"
    }
}

UpdateAreaState:
    GoSub, UpdateLocationControls
return

ToggleCustomLocation:
    Gui, Submit, NoHide
    global TooltipMap
    
    custom_tooltip_text := "Disable 'Custom-Location' to configure locations and selling."
    if (EnableCustomLocation) {
        GuiControl, +c32CD32, EnableCustomLocation
        GuiControl,, EnableCustomLocation, Custom-Location Enabled

        Loop, 3 {
            GuiControl, Disable, AreaEnabled%A_Index%
            GuiControl, Disable, AreaSelection%A_Index%
            TooltipMap["AreaEnabled" . A_Index] := custom_tooltip_text
            TooltipMap["AreaSelection" . A_Index] := custom_tooltip_text
        }
        
        GuiControl, Disable, EnableAutoSell
        GuiControl, Disable, EnableInstantSell
        TooltipMap["EnableAutoSell"] := custom_tooltip_text
        TooltipMap["EnableInstantSell"] := custom_tooltip_text

    } else {
        GuiControl, +c8B0000, EnableCustomLocation
        GuiControl,, EnableCustomLocation, Custom-Location Disabled
        
        Loop, 3 {
            GuiControl, Enable, AreaEnabled%A_Index%
            GuiControl, Enable, AreaSelection%A_Index%
            TooltipMap.Remove("AreaEnabled" . A_Index)
            TooltipMap.Remove("AreaSelection" . A_Index)
        }
        GuiControl, Enable, EnableAutoSell
        GuiControl, Enable, EnableInstantSell
        TooltipMap.Remove("EnableAutoSell")
        TooltipMap.Remove("EnableInstantSell")
    }
    GoSub, UpdateLocationControls
return

OnLocationChange:
    Gui, Submit, NoHide
    global activeAreaSelection1, activeAreaSelection2, activeAreaSelection3
    
    trigger_control := A_GuiControl
    trigger_slot_num := SubStr(trigger_control, StrLen("AreaSelection") + 1)

    GuiControlGet, new_selection, , %trigger_control%
    
    if (trigger_slot_num = 1)
        old_selection := activeAreaSelection1
    else if (trigger_slot_num = 2)
        old_selection := activeAreaSelection2
    else
        old_selection := activeAreaSelection3
    
    if (new_selection = old_selection)
        return

    other_slot_num_to_swap := 0
    Loop, 3 {
        current_loop_slot_num := A_Index
        if (current_loop_slot_num = trigger_slot_num)
            continue
        
        GuiControlGet, other_slot_selection, , AreaSelection%current_loop_slot_num%
        if (new_selection = other_slot_selection) {
            other_slot_num_to_swap := current_loop_slot_num
            break
        }
    }

    if (other_slot_num_to_swap > 0) {
        other_control := "AreaSelection" . other_slot_num_to_swap
        GuiControl, Choose, %other_control%, %old_selection%

        if (trigger_slot_num = 1)
            activeAreaSelection1 := new_selection
        else if (trigger_slot_num = 2)
            activeAreaSelection2 := new_selection
        else if (trigger_slot_num = 3)
            activeAreaSelection3 := new_selection

        if (other_slot_num_to_swap = 1)
            activeAreaSelection1 := old_selection
        else if (other_slot_num_to_swap = 2)
            activeAreaSelection2 := old_selection
        else if (other_slot_num_to_swap = 3)
            activeAreaSelection3 := old_selection
    } else {
        if (trigger_slot_num = 1)
            activeAreaSelection1 := new_selection
        else if (trigger_slot_num = 2)
            activeAreaSelection2 := new_selection
        else if (trigger_slot_num = 3)
            activeAreaSelection3 := new_selection
    }
    
    GoSub, UpdateLocationControls
return

ToggleAutoSell:
    Gui, Submit, NoHide
    if (EnableAutoSell) {
        GuiControl, +c32CD32, EnableAutoSell
        GuiControl,, EnableAutoSell, Merchant-Auto-Sell Enabled
        GuiControl,, EnableInstantSell, 0
        GoSub, ToggleInstantSell
    } else {
        GuiControl, +c8B0000, EnableAutoSell
        GuiControl,, EnableAutoSell, Merchant-Auto-Sell Disabled
    }
return

ToggleInstantSell:
    Gui, Submit, NoHide
    if (EnableInstantSell) {
        GuiControl, +c32CD32, EnableInstantSell
        GuiControl,, EnableInstantSell, Instant-Sell-Gamepass Enabled
        GuiControl,, EnableAutoSell, 0
        GoSub, ToggleAutoSell
    } else {
        GuiControl, +c8B0000, EnableInstantSell
        GuiControl,, EnableInstantSell, Instant-Sell-Gamepass Disabled
    }
return

ToggleRenewLuck:
    GuiControlGet, renewLuck,, RenewLuck
    global TooltipMap
    if (renewLuck) {
        GuiControl, Enable, LuckPotions
        TooltipMap.Remove("LuckPotions")
    } else {
        GuiControl, Disable, LuckPotions
        GuiControl,, LuckPotions, 0
        TooltipMap["LuckPotions"] := "Tick the 'Basic Luck' checkbox to enable this."
        GoSub, UpdateLuckPotions
    }
return

UpdateLuckPotions:
    GuiControlGet, luckCount,, LuckPotions
    luckCount := (luckCount ~= "^\d+$") ? luckCount : 0
    duration := Round((luckCount * 10) / 60, 2)
    GuiControl,, LuckDurationText, You will have %duration% hours of Luck.
return

ToggleRenewCapacity:
    GuiControlGet, renewCap,, RenewCapacity
    global TooltipMap
    if (renewCap) {
        GuiControl, Enable, CapacityPotions
        TooltipMap.Remove("CapacityPotions")
    } else {
        GuiControl, Disable, CapacityPotions
        GuiControl,, CapacityPotions, 0
        TooltipMap["CapacityPotions"] := "Tick the 'Basic Capacity' checkbox to enable this."
        GoSub, UpdateCapacityPotions
    }
return

UpdateCapacityPotions:
    GuiControlGet, capCount,, CapacityPotions
    capCount := (capCount ~= "^\d+$") ? capCount : 0
    duration := Round((capCount * 10) / 60, 2)
    GuiControl,, CapacityDurationText, You will have %duration% hours of Capacity.
return

ToggleRenewGreaterLuck:
    GuiControlGet, renew,, RenewGreaterLuck
    global TooltipMap
    if (renew) {
        GuiControl, Enable, GreaterLuckPotions
        TooltipMap.Remove("GreaterLuckPotions")
    } else {
        GuiControl, Disable, GreaterLuckPotions
        GuiControl,, GreaterLuckPotions, 0
        TooltipMap["GreaterLuckPotions"] := "Tick the 'Greater Luck' checkbox to enable this."
        GoSub, UpdateGreaterLuckPotions
    }
return

UpdateGreaterLuckPotions:
    GuiControlGet, count,, GreaterLuckPotions
    count := (count ~= "^\d+$") ? count : 0
    duration := Round((count * 20) / 60, 2)
    GuiControl,, GreaterLuckDurationText, You will have %duration% hours of Greater Luck.
return

ToggleRenewGreaterCapacity:
    GuiControlGet, renew,, RenewGreaterCapacity
    global TooltipMap
    if (renew) {
        GuiControl, Enable, GreaterCapacityPotions
        TooltipMap.Remove("GreaterCapacityPotions")
    } else {
        GuiControl, Disable, GreaterCapacityPotions
        GuiControl,, GreaterCapacityPotions, 0
        TooltipMap["GreaterCapacityPotions"] := "Tick the 'Greater Capacity' checkbox to enable this."
        GoSub, UpdateGreaterCapacityPotions
    }
return

UpdateGreaterCapacityPotions:
    GuiControlGet, count,, GreaterCapacityPotions
    count := (count ~= "^\d+$") ? count : 0
    duration := Round((count * 20) / 60, 2)
    GuiControl,, GreaterCapacityDurationText, You will have %duration% hours of Greater Capacity.
return

ToggleRenewLuckTotem:
    GuiControlGet, renew,, RenewLuckTotem
    global TooltipMap
    if (renew) {
        GuiControl, Enable, LuckTotemCount
        TooltipMap.Remove("LuckTotemCount")
    } else {
        GuiControl, Disable, LuckTotemCount
        GuiControl,, LuckTotemCount, 0
        TooltipMap["LuckTotemCount"] := "Tick the 'Luck Totems' checkbox to enable this."
    }
return

ToggleRenewStrengthTotem:
    GuiControlGet, renew,, RenewStrengthTotem
    global TooltipMap
    if (renew) {
        GuiControl, Enable, StrengthTotemCount
        TooltipMap.Remove("StrengthTotemCount")
    } else {
        GuiControl, Disable, StrengthTotemCount
        GuiControl,, StrengthTotemCount, 0
        TooltipMap["StrengthTotemCount"] := "Tick the 'Strength Totems' checkbox to enable this."
    }
return

ToggleRenewMerchantsPotion:
    GuiControlGet, renew,, RenewMerchantsPotion
    global TooltipMap
    if (renew) {
        GuiControl, Enable, MerchantsPotionCount
        TooltipMap.Remove("MerchantsPotionCount")
    } else {
        GuiControl, Disable, MerchantsPotionCount
        GuiControl,, MerchantsPotionCount, 0
        TooltipMap["MerchantsPotionCount"] := "Tick the 'Merchant''s Potion' checkbox to enable this."
    }
return

UpdateLocationControls:
    Gui, Submit, NoHide
    global TooltipMap, EnableCustomLocation

    if (EnableCustomLocation) {
        return
    }

    totalEnabledAreas := (AreaEnabled1 + AreaEnabled2 + AreaEnabled3)

    Loop, 3
    {
        GuiControlGet, isSlotEnabled, , AreaEnabled%A_Index%

        if (!isSlotEnabled)
        {
            GuiControl, Disable, AreaSelection%A_Index%
            GuiControl, Disable, AreaDuration%A_Index%
            TooltipMap["AreaSelection" . A_Index] := "Enable Slot " . A_Index . " to configure."
            TooltipMap["AreaDuration" . A_Index] := "Enable Slot " . A_Index . " to configure."
            continue
        }

        GuiControl, Enable, AreaSelection%A_Index%
        TooltipMap.Remove("AreaSelection" . A_Index)
        GuiControlGet, currentSelection, , AreaSelection%A_Index%
        isInfernalHeart := (currentSelection = "THE INFERNAL HEART")

        if (totalEnabledAreas = 1)
        {
            if (isInfernalHeart)
            {
                GuiControl,, AreaDuration%A_Index%, -
            }
            else
            {
                GuiControl,, AreaDuration%A_Index%, Infinite
            }
            GuiControl, Disable, AreaDuration%A_Index%
            TooltipMap["AreaDuration" . A_Index] := "Duration is not applicable when only one location is enabled."
        }
        else
        {
            GuiControl, Enable, AreaDuration%A_Index%
            TooltipMap.Remove("AreaDuration" . A_Index)
            GuiControlGet, currentDuration, , AreaDuration%A_Index%
            if (currentDuration = "-")
            {
                GuiControl,, AreaDuration%A_Index%, 30
            }
            else if (currentDuration = "Infinite")
            {
                GuiControl,, AreaDuration%A_Index%, 60
            }
        }
    }
return

buyPotionAlignment:
    Sleep, 300
    Loop, 40 {
        Send, {WheelUp}
        Sleep, 10
    }
    Sleep, 200
    Loop, 4 {
        Send, {WheelDown}
        Sleep, 10
    }
	Sleep, 200
Return

finishedBuyPotionAlignment:
    Sleep, 300
    Loop, 40 {
        Send, {WheelUp}
        Sleep, 10
    }
    Sleep, 200
    Loop, 8 {
        Send, {WheelDown}
        Sleep, 10
    }
	Sleep, 200
Return

GuiClose:
    ExitApp
return

SaveChanges:
    SaveSettings()
    ToolTip, Settings Saved!
    SetTimer, RemoveToolTip, -2000
return

RemoveToolTip:
    ToolTip
return

~F6 up::
    Critical
    if (!running) {
        Gui, Submit, NoHide
        SaveSettings()

		if (EnableCustomLocation) {
			running := true
			paused := false
			mainStopped := false
			Gui, Hide
			holdTime := GetHoldTime(DigspeedInput)
			SetTimer, MainLoopTimer, -10
			return
		}

        enabledCount := 0
        Loop, 3 {
            if (AreaEnabled%A_Index%) {
                enabledCount++
            }
        }

        if (enabledCount = 0) {
            MsgBox, 48, Ornate Macro Error, You must enable at least one location.
            return
        }

        if (enabledCount = 1) {
            Loop, 3 {
                if (AreaEnabled%A_Index% and AreaSelection%A_Index% = "THE INFERNAL HEART") {
                    MsgBox, 48, Ornate Macro Error, You cannot choose Infernal Heart on its Own!`nEnable another Slot please.
                    return
                }
            }
        }

        Loop, 3 {
            if (AreaEnabled%A_Index%) {
                currentSelection := AreaSelection%A_Index%
                currentDuration := AreaDuration%A_Index%
                isInfernalHeart := (currentSelection = "THE INFERNAL HEART")

                if (isInfernalHeart) {
                    if (currentDuration < 5 or currentDuration > 30) {
                        MsgBox, 48, Ornate Macro Error, Duration for Infernal Heart must be between 5 and 30 minutes!
                        return
                    }
                } else if (totalEnabledAreas > 1 and currentDuration < 10) {
                    MsgBox, 48, Ornate Macro Error, Duration for locations cannot be less than 10 minutes!
                    return
                }
            }
        }

        currentMinute := A_Min
        IHD := 45 - currentMinute
        global previousIHRange := GetIHD_Range(IHD)

        currentAreaIndex := FindInitialArea()
        if (currentAreaIndex = 0) {
            MsgBox, 48, Ornate Macro Error, You must enable at least one location.
            return
        }

        running := true
        paused := false
        mainStopped := true
        hasSwitchedToIH := false

        SetTimer, LaunchSequence, -100
    }
return

LaunchSequence:
    Gui, Hide
    SendReset()
    global luckTotemsRemaining := (RenewLuckTotem and LuckTotemCount > 0) ? LuckTotemCount : 0
    global strengthTotemsRemaining := (RenewStrengthTotem and StrengthTotemCount > 0) ? StrengthTotemCount : 0
    global merchantsPotionsRemaining := (RenewMerchantsPotion and MerchantsPotionCount > 0) ? MerchantsPotionCount : 0
    global autoSellCounter := 0
    lastLuckTotemPlacementTime := 0
    lastStrengthTotemPlacementTime := 0
	areaPausedTime1 := 0, areaPausedTime2 := 0, areaPausedTime3 := 0
    currentAreaStartTime := A_TickCount
    holdTime := GetHoldTime(DigspeedInput)

    HandleBuffPurchaseSequence()

    if (!running) {
        mainStopped := true
        return
    }

    mainStopped := false
    SetTimer, StartMainScript, -100
return

FindInitialArea() {
    global AreaEnabled1, AreaEnabled2, AreaEnabled3, AreaSelection1, AreaSelection2, AreaSelection3
    Gui, Submit, NoHide

    currentMinute := A_Min
    IHD := 45 - currentMinute
    isIHTime := (IHD >= 5 and IHD <= 30)

    if (isIHTime) {
        Loop, 3 {
            if (AreaEnabled%A_Index% and AreaSelection%A_Index% = "THE INFERNAL HEART") {
                return A_Index
            }
        }
    }

    Loop, 3 {
        if (AreaEnabled%A_Index%) {
            isIHSlot := (AreaSelection%A_Index% = "THE INFERNAL HEART")
            if (!isIHSlot) {
                return A_Index
            }
        }
    }

    Loop, 3 {
        if (AreaEnabled%A_Index%) {
            return A_Index
        }
    }

    return 0
}

StartMainScript:
    global mainStopped, DigspeedInput, runningScriptPIDs, currentAreaIndex, currentAreaStartTime
    global AreaSelection1, AreaSelection2, AreaSelection3, areaPausedTime1, areaPausedTime2, areaPausedTime3
    Gui, Submit, NoHide

    Loop {
        currentSelection := AreaSelection%currentAreaIndex%
        isInfernalHeart := (currentSelection = "THE INFERNAL HEART")

        if (isInfernalHeart) {
            currentMinute := A_Min
            IHD := 45 - currentMinute

            if (IHD < 5 or IHD > 30) {
                currentAreaIndex := FindNextAreaIndex(currentAreaIndex)
                continue
            }
        }
        break
    }

	pausedTime := areaPausedTime%currentAreaIndex%
	if (pausedTime > 0) {
		currentAreaStartTime := A_TickCount - pausedTime
		areaPausedTime%currentAreaIndex% := 0
	} else {
		currentAreaStartTime := A_TickCount
	}

    scriptNum := GetSelectedScriptNumber(currentSelection)
    scriptFile := "Script" . scriptNum . ".ahk"

    mainStopped := true
    Run, %scriptFile% %DigspeedInput%, , , tempPID
    runningScriptPIDs[scriptNum] := tempPID
    Process, WaitClose, %tempPID%
    runningScriptPIDs[scriptNum] := 0

    if (!running)
        return

    mainStopped := false
    SetTimer, MainLoopTimer, -10
return

MainLoopTimer:
    MainLoop()
return

MainLoop() {
    global

    while (running and !mainStopped) {
        if (!EnableCustomLocation) {
            if (EnableAutoSell and RenewMerchantsPotion and merchantsPotionsRemaining > 0 and nextMerchantPotionTime > 0 and A_TickCount >= nextMerchantPotionTime) {
                mainStopped := true
                UseMerchantsPotion()
                merchantsPotionsRemaining--
                nextMerchantPotionTime := 0
                SetTimer, StartMainScript, -100
                return
            }
            if (CheckForInfernalHeartInterrupt()) {
                continue
            }
            if (CheckAndPerformSwitch()) {
                continue
            }
        }
        
        effectiveTime := GetEffectiveGrindTime()

        if (effectiveTime >= 25 and !EnableCustomLocation) {
            if (RenewLuckTotem and luckTotemsRemaining > 0 and (A_TickCount - lastLuckTotemPlacementTime > totemCooldown)) {
                PlaceSingleLuckTotem()
                luckTotemsRemaining--
                lastLuckTotemPlacementTime := A_TickCount
            }

            if (RenewStrengthTotem and strengthTotemsRemaining > 0 and (A_TickCount - lastStrengthTotemPlacementTime > totemCooldown)) {
                PlaceSingleStrengthTotem()
                strengthTotemsRemaining--
                lastStrengthTotemPlacementTime := A_TickCount
            }
        }
        
        if (!EnableCustomLocation)
            SetTimer, DiggingFallback, % -(DiggingFallbackDelay * 1000)

        while (running and !mainStopped) {
            
            if (EnableAutoSell and !EnableCustomLocation) {
                if (LeftOfPan()) {
                    if (panEmptyStartTime = 0) {
                        panEmptyStartTime := A_TickCount
                    }
                } else {
                    panEmptyStartTime := 0
                }
                if (panEmptyStartTime > 0 and (A_TickCount - panEmptyStartTime > 5000)) {
                    if (!EnableCustomLocation)
                        SetTimer, DiggingFallback, Off
                    RunFullAutoSellCycle()
                    panEmptyStartTime := 0
                    if (sellCycleCausedReset) {
                        SetTimer, StartMainScript, -100
                        return
                    }
                    continue 2
                }
            }

            if (RightOfPan()) {
                if (!EnableCustomLocation)
                    SetTimer, DiggingFallback, Off
                break
            }

            if (CenterOfT()) {
                Sleep, 20
                
                digStartTime := A_TickCount
                Click, down
                
                while (A_TickCount - digStartTime < holdTime) {
                    if (!running or mainStopped) {
                        Click, up
                        return
                    }
                    Sleep, 15
                }
                Click, up
                Sleep, 15
            }

            if (!running or mainStopped)
                return
            Sleep, 10
        }
        if (!running or mainStopped) {
            if (!EnableCustomLocation)
                SetTimer, DiggingFallback, Off
            return
		}

        if (!EnableCustomLocation)
            SetTimer, DiggingFallback, % -(DiggingFallbackDelay * 1000)
        Send, {w down}
        while (running and !mainStopped) {
            if (CenterOfP()) {
                Sleep, 100
                break
            }
            if (!running or mainStopped)
                break
            Sleep, 50
        }
        Send, {w up}
        if (!EnableCustomLocation)
            SetTimer, DiggingFallback, Off
        Sleep, 250
        if (!running or mainStopped)
            return

        Loop 10 {
            Click
            Sleep, 25   
        }

        Sleep, 250
        Send, {s down}

        spamActive := 1
        SetTimer, SpamClickTimer, 5
        if (!EnableCustomLocation)
            SetTimer, PanningFallback, % -(PanningFallbackDelay * 1000)
        
        while (running and !mainStopped) {
            if (LeftOfPan()) {
                spamActive := 0
                SetTimer, SpamClickTimer, Off
                if (!EnableCustomLocation)
                    SetTimer, PanningFallback, Off
                DoubleCheckPanEmpty()
                break
            }
            Sleep, 10
        }

        if (!running or mainStopped) {
            if (!EnableCustomLocation)
                SetTimer, PanningFallback, Off
            spamActive := 0
            SetTimer, SpamClickTimer, Off
            Click, up
            Sleep, 100
            Send, {s up}
            return
        }

        if (!EnableCustomLocation)
            SetTimer, DiggingFallback, % -(DiggingFallbackDelay * 1000)
        while (running and !mainStopped) {
            if (CenterOfT()) {
                Sleep, 100
                Send, {s up}
                break
            }
            if (!running or mainStopped) {
                break
            }
            Sleep, 50
        }
        if (!running or mainStopped) {
            return
        }

        if (!EnableCustomLocation)
            SetTimer, DiggingFallback, Off
    }
}

PanningFallback:
    ToolTip, Panning Fallback Triggered!
    SetTimer, RemoveToolTip, -2000
    mainStopped := true
    spamActive := 0
    SetTimer, SpamClickTimer, Off
    Click, up
    Send, {s up}
    
    clickStartTime := A_TickCount
    while (A_TickCount - clickStartTime < 7000) {
        if (!running) return
        Click
        Sleep, 50
    }
    
    SetTimer, RestartFromNavigation, -100
return

DiggingFallback:
    ToolTip, Digging Fallback Triggered!
    SetTimer, RemoveToolTip, -2000
    mainStopped := true
    SetTimer, RestartFromNavigation, -100
Return

RestartFromNavigation:
    SendReset()
    SetTimer, StartMainScript, -100
return

SpamClickTimer:
    SpamClick()
return

SpamClick() {
    global spamActive
    static isDown := false
    static t0 := 0

    if (!spamActive) {
        if (isDown) {
            Click, up
            isDown := false
        }
        return
    }

    if (!isDown) {
        Click, down
        t0 := A_TickCount
        isDown := true
        return
    }

    if (A_TickCount - t0 >= 2000) {
        Click, up
        isDown := false
    }
}

GetEffectiveGrindTime() {
    global
    Gui, Submit, NoHide

    if (totalEnabledAreas <= 1) {
        currentSelection := AreaSelection%currentAreaIndex%
        isInfernalHeart := (currentSelection = "THE INFERNAL HEART")
        if (!isInfernalHeart) {
            return 999
        }
    }

    ihSlotEnabled := false
    Loop, 3 {
        if (A_Index != currentAreaIndex and AreaEnabled%A_Index% and AreaSelection%A_Index% = "THE INFERNAL HEART") {
            ihSlotEnabled := true
            break
        }
    }

    currentSelection := AreaSelection%currentAreaIndex%
    isCurrentSlotIH := (currentSelection = "THE INFERNAL HEART")
    userDuration := AreaDuration%currentAreaIndex%
    currentMinute := A_Min

    if (isCurrentSlotIH) {
        ihd := 45 - currentMinute
        if (ihd < 5 or ihd > 30) {
            return 0
        }
        return Min(ihd, userDuration)
    }

    if (ihSlotEnabled) {
        timeUntilIHWindow = 0
        if (currentMinute >= 15 and currentMinute <= 40) {
            timeUntilIHWindow := 0
        } else if (currentMinute < 15) {
            timeUntilIHWindow := 15 - currentMinute
        } else {
            timeUntilIHWindow := (60 - currentMinute) + 15
        }
        return Min(userDuration, timeUntilIHWindow)
    }

    return userDuration
}

GetIHD_Range(IHD) {
    if (IHD >= 5 and IHD <= 30) {
        return "ACTIVE"
    } else if (IHD >= -14 and IHD <= 4) {
        return "IGNORE"
    } else if (IHD >= 31 and IHD <= 45) {
        return "IGNORE"
    }
    return "OUT_OF_BOUNDS"
}

CheckForInfernalHeartInterrupt() {
    global currentAreaIndex, AreaSelection1, AreaSelection2, AreaSelection3, currentAreaStartTime, areaPausedTime1, areaPausedTime2, areaPausedTime3, previousIHRange
    Gui, Submit, NoHide

    if (AreaSelection%currentAreaIndex% = "THE INFERNAL HEART") {
        return false
    }

    currentMinute := A_Min
    IHD := 45 - currentMinute
    currentIHRange := GetIHD_Range(IHD)

    if (currentIHRange != "ACTIVE") {
        previousIHRange := currentIHRange
        return false
    }

    if (previousIHRange = "ACTIVE") {
        return false
    }
    
    previousIHRange := currentIHRange

    targetSlot := 0
    Loop, 3 {
        if (AreaEnabled%A_Index% and AreaSelection%A_Index% = "THE INFERNAL HEART") {
            targetSlot := A_Index
            break
        }
    }

	if (targetSlot > 0) {
        ToolTip, Infernal Heart is active! Switching...
        SetTimer, RemoveToolTip, -2000
		elapsed := A_TickCount - currentAreaStartTime
		areaPausedTime%currentAreaIndex% := elapsed

		PerformAreaSwitch(targetSlot)
		return true
	}

    return false
}

CheckAndPerformSwitch() {
    global totalEnabledAreas, currentAreaIndex, currentAreaStartTime, AreaDuration1, AreaDuration2, AreaSelection1, AreaSelection2, AreaSelection3, previousIHRange
    Gui, Submit, NoHide

    if (totalEnabledAreas <= 1) {
        return false
    }

    requiredDuration := 0
    currentSelection := AreaSelection%currentAreaIndex%
    isInfernalHeart := (currentSelection = "THE INFERNAL HEART")

    if (isInfernalHeart) {
        currentMinute := A_Min
        IHD := 45 - currentMinute
        currentIHRange := GetIHD_Range(IHD)

        if (previousIHRange = "ACTIVE" and currentIHRange = "IGNORE") {
            ToolTip, Infernal Heart has ended. Switching...
            SetTimer, RemoveToolTip, -2000
            previousIHRange := currentIHRange
            PerformAreaSwitch()
            return true
        }
        
        previousIHRange := currentIHRange

        userDuration := AreaDuration%currentAreaIndex%
        requiredDuration := userDuration

    } else {
        requiredDuration := AreaDuration%currentAreaIndex%
    }

    elapsedMinutes := (A_TickCount - currentAreaStartTime) / 60000
    if (elapsedMinutes >= requiredDuration) {
        PerformAreaSwitch()
        return true
    }

    return false
}

PerformAreaSwitch(targetSlot := 0) {
    global mainStopped, currentAreaIndex, currentAreaStartTime, EnableAutoSell
    mainStopped := true
    Sleep, 500
    if (targetSlot > 0)
        currentAreaIndex := targetSlot
    else
        currentAreaIndex := FindNextAreaIndex(currentAreaIndex)

    currentAreaStartTime := A_TickCount
    
    if (EnableAutoSell) {
        RunFullAutoSellCycle()
        SetTimer, StartMainScript, -100
    } else {
        SetTimer, RestartFromNavigation, -100
    }
}

FindNextAreaIndex(startIndex) {
    global AreaEnabled1, AreaEnabled2, AreaEnabled3, AreaSelection1, AreaSelection2, AreaSelection3, areaPausedTime1, areaPausedTime2, areaPausedTime3
    Gui, Submit, NoHide

    currentMinute := A_Min
    IHD := 45 - currentMinute
    isIHTime := (IHD >= 5 and IHD <= 30)

    if (isIHTime) {
        Loop, 3 {
            if (AreaEnabled%A_Index% and AreaSelection%A_Index% = "THE INFERNAL HEART") {
                return A_Index
            }
        }
    }

    Loop, 3 {
        if (areaPausedTime%A_Index% > 0) {
            isIHSlot := (AreaSelection%A_Index% = "THE INFERNAL HEART")
            if (!isIHSlot) {
                return A_Index
            }
        }
    }

    next := startIndex
    Loop, 3 {
        next++
        if (next > 3)
            next := 1

        if (AreaEnabled%next%) {
            isIHSlot := (AreaSelection%next% = "THE INFERNAL HEART")
            if (!isIHSlot) {
                return next
            }
        }
    }

    if (AreaEnabled%startIndex%) {
        isIHSlot := (AreaSelection%startIndex% = "THE INFERNAL HEART")
        if (!isIHSlot)
            return startIndex
    }

    return 0
}


HandleBuffPurchaseSequence() {
    global
    Gui, Submit, NoHide
    try {
        needsPotions := (RenewLuck and LuckPotions > 0) or (RenewCapacity and CapacityPotions > 0) or (RenewGreaterLuck and GreaterLuckPotions > 0) or (RenewGreaterCapacity and GreaterCapacityPotions > 0)
        needsTotems := (RenewLuckTotem and LuckTotemCount > 0) or (RenewStrengthTotem and StrengthTotemCount > 0)
        needsMerchantsPotions := (EnableInstantSell and RenewMerchantsPotion and MerchantsPotionCount > 0)

        if (needsPotions) {
            PrePresequence()
            PresequenceP()
            movedToCapacity := false
            movedToGreaterLuck := false
            if (RenewLuck and LuckPotions > 0) {
                Loop, %LuckPotions% {
                    CheckStop()
                    BuyBasicLuck()
                    SleepWithCheck(500)
                }
            }
            CheckStop()
            if (RenewCapacity and CapacityPotions > 0) {
                MoveFromBasicToCapacity()
                movedToCapacity := true
                Loop, %CapacityPotions% {
                    CheckStop()
                    BuyBasicCapacity()
                    SleepWithCheck(500)
                }
            }
            CheckStop()
            if (RenewGreaterLuck and GreaterLuckPotions > 0) {
                if (!movedToCapacity) {
                    MoveFromBasicToCapacity()
                }
                MoveFromBasicCapacityToGreaterLuck()
                movedToGreaterLuck := true
                Loop, %GreaterLuckPotions% {
                    CheckStop()
                    BuyGreaterLuck()
                    SleepWithCheck(500)
                }
            }
            CheckStop()
            if (RenewGreaterCapacity and GreaterCapacityPotions > 0) {
                if (!movedToGreaterLuck) {
                    if (!movedToCapacity) {
                        MoveFromBasicToCapacity()
                    }
                    MoveFromBasicCapacityToGreaterLuck()
                }
                MoveFromGreaterLuckToCapacity()
                Loop, %GreaterCapacityPotions% {
                    CheckStop()
                    BuyGreaterCapacity()
                    SleepWithCheck(500)
                }
            }
            CheckStop()
            PostSequence()
        }
        CheckStop()
        if (needsTotems or needsMerchantsPotions) {
            PrePresequence()
            PresequenceTM()
            if (RenewLuckTotem and LuckTotemCount > 0) {
                Loop, %LuckTotemCount% {
                    CheckStop()
                    BuyLuckTotem()
                    SleepWithCheck(500)
                }
            }
            if (needsMerchantsPotions) {
                MoveFromLuckToMerchant()
                Loop, %MerchantsPotionCount% {
                    CheckStop()
                    BuyMerchantsPotion()
                    SleepWithCheck(500)
                }
                merchantsPotionsRemaining := 0
            }

            CheckStop()
            if (RenewStrengthTotem and StrengthTotemCount > 0) {
                if (!needsMerchantsPotions) {
                    MoveFromLuckToMerchant()
                }
                MoveFromMerchantToStrength()
                Loop, %StrengthTotemCount% {
                    CheckStop()
                    BuyStrengthTotem()
                    SleepWithCheck(500)
                }
            }
            CheckStop()
            PostSequence()
        }

    } catch e {
        if (e = "MacroStopped")
            return
        else
            throw e
    }
}

UseMerchantsPotion() {
    try {
        PrePresequence()
        PresequenceTM()
        MoveFromLuckToMerchant()
        BuyMerchantsPotion()
        SendReset()
    } catch e {
        if (e = "MacroStopped")
            return
        else
            throw e
    }
}

RunFullAutoSellCycle() {
    global
    try {
        if (!EnableAutoSell)
            return
        sellCycleCausedReset := false
        autoSellCounter++

        sellCycleCausedReset := true
        SendReset()
        SleepWithCheck(2000)
        RunAutoSellMerchant()
        SendReset()

		if (EnableAutoSell and RenewMerchantsPotion) {
            nextMerchantPotionTime := A_TickCount + (20 * 60 * 1000)
        }
    } catch e {
        if (e = "MacroStopped")
            return
        else
            throw e
    }
}

RunAutoSellMerchant() {
    global MerchantDelay
    Send, {o down}
    Sleep, 800
    Send, {o up}
    Sleep, 50
    SleepWithCheck(200)
    Send, {Left down}
    Sleep, 1280
    Send, {Left up}
    Sleep, 50
    SleepWithCheck(200)
    Send, {w down}
    Sleep, 1700
    Send, {w up}
    Sleep, 50
    SleepWithCheck(200)
	Loop 5 {
		Send, e
	}
	Sleep 300
    Loop, 15 {
        Send, {WheelUp}
        Sleep, 50
    }
    Sleep, 500
    Loop, 2 {
        Send, {WheelDown}
        Sleep, 50
    }
    Sleep 2000
    MerchantM1()
	Loop 3 {
		Click
		Sleep 10
	}
    SleepWithCheck(3500)
    MerchantM2()
	Loop 5 {
		Click
		Sleep 10
	}
    SleepWithCheck(MerchantDelay * 1000)
	Loop, 15 {
        Send, {WheelUp}
        Sleep, 50
    }
    Sleep, 500
    Loop, 8 {
        Send, {WheelDown}
        Sleep, 50
    }
	HotbarMove()
	Sleep 1700
}

PrePresequence() {
    CheckStop()
	HotbarMove()
    Send, {d down}
    SleepWithCheck(900)
    Send, {d up}
    Sleep, 50
    Send, {s down}
    SleepWithCheck(3300)
    Send, {s up}
    Sleep, 50
    Send, {a down}
    SleepWithCheck(600)
    Send, {a up}
    Sleep, 50
    Send, {e down}
    SleepWithCheck(100)
    Send, {e up}
    Sleep, 50
    SleepWithCheck(100)
    Send, {w}
    SleepWithCheck(100)
    FortuneTP()
    Sleep, 50
	Loop 3 {
		Click
	}
    Sleep, 600
	HotbarMove()
}

PresequenceP() {
    CheckStop()
    Send, {w down}
    SleepWithCheck(600)
    Send, {w up}
    Sleep, 50
}

PresequenceTM() {
    CheckStop()
    Send, {d down}
    SleepWithCheck(600)
    Send, {d up}
    Sleep, 50
    Send, {s down}
    SleepWithCheck(5180)
    Send, {s up}
    Sleep, 50
    Send, {Left down}
    SleepWithCheck(700)
    Send, {Left up}
    Sleep, 50
    Send, {w down}
    SleepWithCheck(1500)
    Send, {w up}
    Sleep, 50
}

PostSequence() {
    CheckStop()
    SendReset()
}

BuyBasicLuck() {
    CheckStop()
	GoSub, buyPotionAlignment
    Sleep, 70
	Loop 3 {
		Send, {e}
	}
    Sleep, 90
	Loop 2 {
		SafeMoveRelative(0.420, 0.670)
		Sleep 30
		Click
		SafeMoveRelative(0.421, 0.671)
		Sleep 30
		Click
		SafeMoveRelative(0.419, 0.669)
		Sleep 30
		Click
	}
    Sleep, 100
	GoSub, finishedBuyPotionAlignment
}

BuyBasicCapacity() {
    CheckStop()
	GoSub, buyPotionAlignment
    Sleep, 70
	Loop 3 {
		Send, {e}
	}
    Sleep, 90
	Loop 2 {
		SafeMoveRelative(0.420, 0.670)
		Sleep 30
		Click
		SafeMoveRelative(0.421, 0.671)
		Sleep 30
		Click
		SafeMoveRelative(0.419, 0.669)
		Sleep 30
		Click
	}
    Sleep, 100
	GoSub, finishedBuyPotionAlignment
}

BuyGreaterLuck() {
    CheckStop()
	GoSub, buyPotionAlignment
    Sleep, 70
	Loop 3 {
		Send, {e}
	}
    Sleep, 90
	Loop 2 {
		SafeMoveRelative(0.420, 0.670)
		Sleep 30
		Click
		SafeMoveRelative(0.421, 0.671)
		Sleep 30
		Click
		SafeMoveRelative(0.419, 0.669)
		Sleep 30
		Click
	}
    Sleep, 100
	GoSub, finishedBuyPotionAlignment
}

BuyGreaterCapacity() {
    CheckStop()
	GoSub, buyPotionAlignment
    Sleep, 70
	Loop 3 {
		Send, {e}
	}
    Sleep, 90
	Loop 2 {
		SafeMoveRelative(0.420, 0.670)
		Sleep 30
		Click
		SafeMoveRelative(0.421, 0.671)
		Sleep 30
		Click
		SafeMoveRelative(0.419, 0.669)
		Sleep 30
		Click
	}
    Sleep, 100
	GoSub, finishedBuyPotionAlignment
}

BuyLuckTotem() {
    CheckStop()
    Sleep, 70
	Loop 3 {
		Send, {e}
	}
    Sleep, 90
	Loop 2 {
		SafeMoveRelative(0.420, 0.670)
		Sleep 30
		Click
		SafeMoveRelative(0.421, 0.671)
		Sleep 30
		Click
		SafeMoveRelative(0.419, 0.669)
		Sleep 30
		Click
	}
    Sleep, 100
}

BuyStrengthTotem() {
    CheckStop()
    Sleep, 70
	Loop 3 {
		Send, {e}
	}
    Sleep, 90
	Loop 2 {
		SafeMoveRelative(0.420, 0.670)
		Sleep 30
		Click
		SafeMoveRelative(0.421, 0.671)
		Sleep 30
		Click
		SafeMoveRelative(0.419, 0.669)
		Sleep 30
		Click
	}
    Sleep, 100
}

BuyMerchantsPotion() {
    CheckStop()
	GoSub, buyPotionAlignment
    Sleep, 70
	Loop 3 {
		Send, {e}
	}
    Sleep, 90
	Loop 2 {
		SafeMoveRelative(0.420, 0.670)
		Sleep 30
		Click
		SafeMoveRelative(0.421, 0.671)
		Sleep 30
		Click
		SafeMoveRelative(0.419, 0.669)
		Sleep 30
		Click
	}
    Sleep, 100
	GoSub, finishedBuyPotionAlignment
}

MoveFromBasicToCapacity() {
    CheckStop()
    Send, {d down}
    SleepWithCheck(320)
    Send, {d up}
    Sleep, 50
}

MoveFromBasicCapacityToGreaterLuck() {
    CheckStop()
    Send, {d down}
    SleepWithCheck(460)
    Send, {d up}
    Sleep, 50
}

MoveFromGreaterLuckToCapacity() {
    CheckStop()
    Send, {d down}
    SleepWithCheck(320)
    Send, {d up}
    Sleep, 50
}

MoveFromLuckToMerchant() {
    CheckStop()
    Send, {d down}
    SleepWithCheck(420)
    Send, {d up}
    Sleep, 50
    Send, {w down}
    SleepWithCheck(390)
    Send, {w up}
    Sleep, 50
}

MoveFromMerchantToStrength() {
    CheckStop()
    Send, {d down}
    Sleep, 660
    Send, {d up}
    Sleep, 50
    Send, {w down}
    Sleep, 1100
    Send, {w up}
}

PlaceSingleLuckTotem() {
    Send, g
    Sleep, 100
	InvSearchBar()
    Sleep, 100
    Click
    Sleep, 100
    Send Luck Totem
    Sleep, 120
	InvTotemClick()
    Sleep, 100
    Click
    Sleep, 100
    Send, g
    Sleep, 120
    Click
    Sleep, 320
    Send, 1
    Sleep, 120
}

PlaceSingleStrengthTotem() {
    Send, g
    Sleep, 100
	InvSearchBar()
    Sleep, 100
    Click
    Sleep, 100
    Send Strength Totem
    Sleep, 120
	InvTotemClick()
    Sleep, 100
    Click
    Sleep, 100
    Send, g
    Sleep, 120
    Click
    Sleep, 320
    Send, 1
    Sleep, 120
}

GetSelectedScriptNumber(locationName) {
    global scriptLabels
    Loop, % scriptLabels.MaxIndex() {
        if (locationName = scriptLabels[A_Index])
            return A_Index
    }
    return 1
}

GetHoldTime(digSpeed) {
    if (digSpeed <= 0)
        digSpeed := 1
    fullResult := Round(66900 / (digSpeed + 9))
    lastResult := SubStr(fullResult, 1, 3)
    return lastResult
}

SleepWithCheck(ms) {
    global running
    start := A_TickCount
    while (A_TickCount - start < ms) {
        if (!running)
            break
        Sleep, 50
    }
}

SendReset() {
    global ResetDelay
    CheckStop()
    Send, {Esc}
    SleepWithCheck(100)
    Send, r
    Sleep, 100
    Send, {a}
    Sleep, 100
    SleepWithCheck(100)
    Send, {Enter}
    SleepWithCheck(ResetDelay * 1000)
}

LoadSettings() {
    global
    
    IniRead, AreaEnabled1, %settingsFile%, Locations, AreaEnabled1, 0
    IniRead, AreaSelection1, %settingsFile%, Locations, AreaSelection1, % scriptLabels[1]
    IniRead, AreaDuration1, %settingsFile%, Locations, AreaDuration1, 60
    IniRead, AreaEnabled2, %settingsFile%, Locations, AreaEnabled2, 0
    IniRead, AreaSelection2, %settingsFile%, Locations, AreaSelection2, % scriptLabels[2]
    IniRead, AreaDuration2, %settingsFile%, Locations, AreaDuration2, 60
    IniRead, AreaEnabled3, %settingsFile%, Locations, AreaEnabled3, 0
    IniRead, AreaSelection3, %settingsFile%, Locations, AreaSelection3, % scriptLabels[3]
    IniRead, AreaDuration3, %settingsFile%, Locations, AreaDuration3, 60
    IniRead, EnableCustomLocation, %settingsFile%, CustomLocation, EnableCustomLocation, 0
    IniRead, EnableAutoSell, %settingsFile%, AutoSell, EnableAutoSell, 0
    IniRead, EnableInstantSell, %settingsFile%, AutoSell, EnableInstantSell, 0
    IniRead, DigspeedInput, %settingsFile%, Delays, DigspeedInput, 123
    IniRead, ResetDelay, %settingsFile%, Delays, ResetDelay, 13
    IniRead, MerchantDelay, %settingsFile%, Delays, MerchantDelay, 5
    IniRead, DiggingFallbackDelay, %settingsFile%, Delays, DiggingFallbackDelay, 17
    IniRead, PanningFallbackDelay, %settingsFile%, Delays, PanningFallbackDelay, 17

    activeAreaSelection1 := AreaSelection1
    activeAreaSelection2 := AreaSelection2
    activeAreaSelection3 := AreaSelection3

    GuiControl,, DigspeedInput, %DigspeedInput%
    GuiControl,, ResetDelay, %ResetDelay%
    GuiControl,, MerchantDelay, %MerchantDelay%
    GuiControl,, AreaEnabled1, %AreaEnabled1%
    GuiControl, Choose, AreaSelection1, %AreaSelection1%
    GuiControl,, AreaDuration1, %AreaDuration1%
    GuiControl,, AreaEnabled2, %AreaEnabled2%
    GuiControl, Choose, AreaSelection2, %AreaSelection2%
    GuiControl,, AreaDuration2, %AreaDuration2%
    GuiControl,, AreaEnabled3, %AreaEnabled3%
    GuiControl, Choose, AreaSelection3, %AreaSelection3%
    GuiControl,, AreaDuration3, %AreaDuration3%
    GuiControl,, EnableCustomLocation, %EnableCustomLocation%
    GuiControl,, EnableAutoSell, %EnableAutoSell%
    GuiControl,, EnableInstantSell, %EnableInstantSell%
    GuiControl,, DiggingFallbackDelay, %DiggingFallbackDelay%
    GuiControl,, PanningFallbackDelay, %PanningFallbackDelay%

    GoSub, ToggleAutoSell
    GoSub, ToggleInstantSell
    
    if (EnableCustomLocation) {
        GoSub, ToggleCustomLocation
    }
    
    GoSub, UpdateLocationControls
}

SaveSettings() {
    global
    
    GuiControlGet, AreaEnabled1,, AreaEnabled1
    GuiControlGet, AreaDuration1,, AreaDuration1
    GuiControlGet, AreaEnabled2,, AreaEnabled2
    GuiControlGet, AreaDuration2,, AreaDuration2
    Gui, Submit, NoHide
    GuiControlGet, AreaEnabled3,, AreaEnabled3
    GuiControlGet, AreaDuration3,, AreaDuration3
    GuiControlGet, EnableCustomLocation,, EnableCustomLocation
    GuiControlGet, EnableAutoSell,, EnableAutoSell
    GuiControlGet, EnableInstantSell,, EnableInstantSell
    GuiControlGet, DigspeedInput,, DigspeedInput
    GuiControlGet, ResetDelay,, ResetDelay
    GuiControlGet, MerchantDelay,, MerchantDelay
    GuiControlGet, DiggingFallbackDelay,, DiggingFallbackDelay
    GuiControlGet, PanningFallbackDelay,, PanningFallbackDelay

    IniWrite, %AreaEnabled1%, %settingsFile%, Locations, AreaEnabled1
    IniWrite, %activeAreaSelection1%, %settingsFile%, Locations, AreaSelection1
    IniWrite, %AreaDuration1%, %settingsFile%, Locations, AreaDuration1
    IniWrite, %AreaEnabled2%, %settingsFile%, Locations, AreaEnabled2
    IniWrite, %activeAreaSelection2%, %settingsFile%, Locations, AreaSelection2
    IniWrite, %AreaDuration2%, %settingsFile%, Locations, AreaDuration2
    IniWrite, %AreaEnabled3%, %settingsFile%, Locations, AreaEnabled3
    IniWrite, %activeAreaSelection3%, %settingsFile%, Locations, AreaSelection3
    IniWrite, %AreaDuration3%, %settingsFile%, Locations, AreaDuration3
    IniWrite, %EnableCustomLocation%, %settingsFile%, CustomLocation, EnableCustomLocation
    IniWrite, %EnableAutoSell%, %settingsFile%, AutoSell, EnableAutoSell
    IniWrite, %EnableInstantSell%, %settingsFile%, AutoSell, EnableInstantSell
    IniWrite, %DigspeedInput%, %settingsFile%, Delays, DigspeedInput
    IniWrite, %ResetDelay%, %settingsFile%, Delays, ResetDelay
    IniWrite, %MerchantDelay%, %settingsFile%, Delays, MerchantDelay
    IniWrite, %DiggingFallbackDelay%, %settingsFile%, Delays, DiggingFallbackDelay
    IniWrite, %PanningFallbackDelay%, %settingsFile%, Delays, PanningFallbackDelay
}
