/*
Natro Macro (https://github.com/NatroTeam/NatroMacro)
Copyright © Natro Team (https://github.com/NatroTeam)

This file is part of Natro Macro. Our source code will always be open and available.

Natro Macro is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation,
either version 3 of the License, or (at your option) any later version.

Natro Macro is distributed in the hope that it will be useful. This does not give you the right to steal sections from our code, distribute it under your own name, then slander the macro.

You should have received a copy of the license along with Natro Macro. If not, please redownload from an official source.
*/

; @Note This file is used for UNIFIED functions between AutoPlanters and ManualPlanters.

global PlanterEstPercent1, PlanterEstPercent2, PlanterEstPercent3
global PlanterNectar1, PlanterNectar2, PlanterNectar3

global MPlanterSmoking1, MPlanterSmoking2, MPlanterSmoking3
global PlanterHarvestNow1, PlanterHarvestNow2, PlanterHarvestNow3

global PlanterGlitter1, PlanterGlitter2, PlanterGlitter3
global PlanterGlitterC1, PlanterGlitterC2, PlanterGlitterC3
global PlanterHarvestFull1, PlanterHarvestFull2, PlanterHarvestFull3
global PlanterSS1, PlanterSS2, PlanterSS3

nm_planter() => (mp_planter(), ap_planter())

pl_planterInterrupted(placing := false) {
    global AutoFieldBoostActive, FieldLastBoosted, FieldLastBoostedBy
    if PlanterMode = PlanterRules.Automatic && AutoFieldBoostActive && FieldLastBoostedBy = "dice" {
        elapsed := nowUnix() - FieldLastBoosted
        if elapsed > PlanterRules.DiceWindowStart && elapsed < PlanterRules.DiceWindowEnd
            return true
    }

    planterGlitter := placing && PlanterMode = PlanterRules.Manual
        && (LastGlitter = PlanterGlitter1 || LastGlitter = PlanterGlitter2 || LastGlitter = PlanterGlitter3)
    return nm_NightInterrupt() || nm_MondoInterrupt() || nm_GatherBoostInterrupt(planterGlitter)
}

pl_savePlanterSlot(index, changes) {
    global
    local prefix, value, key

    for prefix, value in changes.OwnProps() {
        key := prefix index
        if %key% == value
            continue
        %key% := value
        IniWrite value, PlanterRules.AutoConfig, "Planters", key
    }
}

pl_fieldNectar(field) => PlanterData.Has(field) ? PlanterData[field].Nectar : "None"

pl_findPlanterInField(field, name, atField) {
    if !atField {
        nm_setShiftLock(false)
        nm_Reset(1, pl_planterBeeWait(field))
        nm_OpenMenu("itemmenu")
        nm_setStatus("Traveling", name " (" field ")")
        if pl_planterInterrupted(true) || !pl_gotoPlanter(field, false) {
            nm_endWalk()
            return "Interrupted"
        }
    }

    pos := nm_InventorySearch(name, "up", PlanterRules.InventoryScroll, , , , &unread)
    if !atField {
        arrived := KeyWait("F14", PlanterRules.WalkTimeout)
        nm_endWalk()
        if !arrived
            return "Interrupted"
    }
    if result := pl_waitForPlanterField(field)
        return result

    if !pos {
        nm_setStatus(unread ? "Error" : "Missing", unread ? "Unable to read inventory!" : name)
        return unread ? "Interrupted" : "Missing"
    }

    return pos
}

pl_planterPrompt(choice, &clicked?, prompt_timeout := 10000) {
    global windowX, windowY, windowWidth, windowHeight
    static prompt_width := 500, prompt_height := 200, top_offset := 75
    static clear_timeout := 15000, stable_frames := 2
    static retry_ms := 750, hover_ms := 150, park_x := 350, park_y := 100

    clicked := false
    if !(hwnd := GetRobloxHWND())
        return false

    started := A_TickCount, clear := 0, retry_at := 0
    
    while A_TickCount - started < (clicked ? clear_timeout : prompt_timeout) {
        if !GetRobloxClientPos(hwnd)
            return false

        x := windowX + (windowWidth - prompt_width) // 2
        y := windowY + windowHeight // 2 - top_offset
        screen := Gdip_BitmapFromScreen(x "|" y "|" prompt_width "|" prompt_height)

        if screen <= 1 {
            clear := 0
            Sleep PlanterRules.PollMs
            continue
        }

        ocr_lines := 0
        found := nm_textPrompt(screen, choice, &dx, &dy, &ocr_lines)
        visible := found || (clicked && nm_textPrompt(screen, choice = "Yes" ? "No" : "Yes", , , &ocr_lines))
        Gdip_DisposeImage(screen)

        if found && A_TickCount >= retry_at {
            MouseMove x + dx, y + dy
            Sleep hover_ms
            Click
            MouseMove windowX + park_x, windowY + GetYOffset(hwnd) + park_y
            if !clicked
                started := A_TickCount
            clicked := true
            retry_at := A_TickCount + retry_ms
        }

        if clicked {
            clear := visible ? 0 : clear + 1
            if clear >= stable_frames
                return true
        }

        Sleep PlanterRules.PollMs
    }

    return false
}

pl_placePlanter(task, atField := false) {
    global windowX, windowY
    static inventory_x := 1, inventory_y := 2

    if pl_planterInterrupted(true)
        return "Interrupted"

    nm_updateAction("Planters")
    pos := pl_findPlanterInField(task.Field, task.Name, atField)
    if youDied
        return "Busy"

    if !IsObject(pos) {
        if pos = "Missing"
            pl_missingPlanter(task.Name, true)
        return pos
    }

    if pl_planterInterrupted(true) || !ActivateRoblox() || !GetRobloxClientPos()
        return "Interrupted"

    if !pl_planterEButton(false) {
        nm_setStatus("Failed", task.Field " already has a planter")
        return "Busy"
    }

    nm_setStatus("Placing", task.Name)
    MouseMove windowX + pos[inventory_x], windowY + pos[inventory_y]
    Click

    if !pl_planterPrompt("Yes", &clicked) {
        if clicked && DisconnectCheck()
            return "Disconnected"
        nm_setStatus("Error", "Placement not confirmed for " task.Name)
        return "Unconfirmed"
    }

    result := pl_planterPlacementResult()
    if result = "Limit"
        pl_planterCapacity(pl_getPlanterSlots(), "Limit")
    if result = "Missing"
        pl_missingPlanter(task.Name, true)
    return result
}

pl_planterMessage(&readOK?) {
    global OCREngine, windowX, windowY, windowWidth, windowHeight

    readOK := false
    if !GetRobloxClientPos()
        return

    width := windowWidth // 2, height := windowHeight // 2
    screen := Gdip_BitmapFromScreen((windowX + width) "|" (windowY + height) "|" width "|" height)
    scaled := Gdip_ResizeBitmap(screen, 2048, Round(height * 2048 / width), 2)

    try {
        message := ""
        for line in OCREngine.ReadFromGpBitmap(scaled).Lines
            message .= line.Text "`n"
        readOK := true
        return message
    } catch
        return
    finally
        Gdip_DisposeImage(screen), Gdip_DisposeImage(scaled)
}

pl_planterPlacementResult() {
    static message_frames := 10
    loop message_frames {
        if youDied
            return DisconnectCheck() ? "Disconnected" : "Busy"
        if message := pl_planterMessage() {
            switch {
                case InStr(message, PlanterRules.Slots " Planters"):
                    nm_setStatus("Error", PlanterRules.Slots " Planters already placed!")
                    return "Limit"
                case InStr(message, "already in"), InStr(message, "in this field"):
                    nm_setStatus("Failed", "This field already has a planter")
                    return "Busy"
                case InStr(message, "already have"):
                    nm_setStatus("Failed", "This planter is already placed")
                    return "Missing"
                case InStr(message, "standing") || InStr(message, "not in a field"):
                    nm_setStatus("Failed", "Not standing in a field")
                    return "Unconfirmed"
            }
        }
        Sleep PlanterRules.PollMs
    }

    promptFrames := 0
    loop 20 {
        if youDied
            return DisconnectCheck() ? "Disconnected" : "Busy"
        if pl_planterProgressBarVisible()
            return "Placed"
        promptFrames := pl_planterEButton(true) ? promptFrames + 1 : 0
        if promptFrames >= 2
            return "Placed"
        if !promptFrames && DisconnectCheck()
            return "Disconnected"
        Sleep promptFrames ? PlanterRules.FrameMs : 1000
    }
    return DisconnectCheck() ? "Disconnected" : "Unconfirmed"
}

pl_planterProgressBarVisible() {
    global windowX, windowY, windowWidth, windowHeight
    static ProgressBar

    if !IsSet(ProgressBar) {
        ProgressBar := Gdip_CreateBitmap(5, 5)
        G := Gdip_GraphicsFromImage(ProgressBar)
        Gdip_GraphicsClear(G, 0xFF567848)
        Gdip_DeleteGraphics(G)
    }

    screen := Gdip_BitmapFromScreen(windowX "|" windowY "|" windowWidth "|" windowHeight)
    if screen <= 1
        return false
    found := Gdip_ImageSearch(screen, ProgressBar) > 0
    Gdip_DisposeImage(screen)

    return found
}

pl_planterEButton(visible) {
    global bitmaps, windowX, windowY, windowWidth

    if !(hwnd := GetRobloxHWND()) || !GetRobloxClientPos(hwnd)
        return false

    x := windowX + windowWidth // 2 - 200
    y := windowY + GetYOffset(hwnd) + 36
    screen := Gdip_BitmapFromScreen(x "|" y "|200|120")
    if screen <= 1
        return false
    found := Gdip_ImageSearch(screen, bitmaps["e_button"], , , , , , 2, , 6)
    Gdip_DisposeImage(screen)
    return found = visible
}

pl_findPlanter(slot) {
    loop 5 {
        if pl_planterEButton(true)
            return true
        Sleep PlanterRules.FrameMs
    }

    nm_setStatus("Searching", slot.Name " (" slot.Field ")")

    return nm_searchForE()
}

pl_gotoPlanter(location, waitEnd := true) {
    global HiveConfirmed := false
    path := paths["gtp"][StrReplace(location, " ")]
    nm_setShiftLock(false)
    nm_createPath(path)
    started := KeyWait("F14", PlanterRules.WalkStart)
    if !waitEnd
        return started

    arrived := started && KeyWait("F14", PlanterRules.WalkTimeout)
    nm_endWalk()
    return arrived
}

pl_planterSS() {
    global
    local field
    Loop PlanterRules.Slots {
        If (PlanterSS%A_Index%) {
            PlanterSS%A_Index% := false
            IniWrite false, PlanterRules.AutoConfig, "Planters", "PlanterSS" A_Index
            field := PlanterField%A_Index%
            if field = "None"
                continue
            nm_setShiftLock(false)
            nm_Reset(1, pl_planterBeeWait(field))
            nm_setStatus("Traveling", PlanterName%A_Index% " (" field ")")
            if !pl_gotoPlanter(field)
                continue

            sendinput "{" ZoomIn " 2}"

            ; fields where the view is initially obstructed
            If field = "Rose" || field = "Mountain Top" {
                sleep 200
                sendinput "{" RotRight " 3}"
            }
            If field = "Bamboo" || field = "Rose" || field = "Cactus" || field = "Mountain Top" {
                loop 3 {
                    sleep 200
                    sendinput "{" ZoomOut " 2}"
                }
            }

            Sleep 2000
            nm_setStatus("Screenshot", (PlanterName%A_Index% . " (" . PlanterField%A_Index% . ")"))
            Sleep 2000
        }
    }
}

pl_planterDetection() {
    static pBMProgressStart, pBMProgressEnd, pBMRemain

    ;defines the bitmaps via hex color
    if !(IsSet(pBMProgressStart) && IsSet(pBMProgressEnd) && IsSet(pBMRemain)) {
        pBMProgressStart := Gdip_CreateBitmap(1,8)
        pGraphics := Gdip_GraphicsFromImage(pBMProgressStart), Gdip_GraphicsClear(pGraphics, 0xff86d570), Gdip_DeleteGraphics(pGraphics)
        pBMProgressEnd := Gdip_CreateBitmap(1,2)
        pGraphics := Gdip_GraphicsFromImage(pBMProgressEnd), Gdip_GraphicsClear(pGraphics, 0xff86d570), Gdip_DeleteGraphics(pGraphics)
        pBMRemain := Gdip_CreateBitmap(1,8)
        pGraphics := Gdip_GraphicsFromImage(pBMRemain), Gdip_GraphicsClear(pGraphics, 0xff567848), Gdip_DeleteGraphics(pGraphics)
    }

    ActivateRoblox()
    GetRobloxClientPos()
    pBMScreen := Gdip_BitmapFromScreen(windowX "|" windowY "|" windowWidth "|" windowHeight)

    if ((sPlanterStart := Gdip_ImageSearch(pBMScreen, pBMProgressStart, &PStart, , , , , , , 5)) = 1) {
        x := SubStr(PStart, 1, InStr(PStart, ",") - 1), y := SubStr(PStart, InStr(PStart, ",") + 1)
        sPlanterEnd := Gdip_ImageSearch(pBMScreen, pBMProgressEnd, &PEnd, x, y, , y + 2, , , 8)
        sPBarEnd := Gdip_ImageSearch(pBMScreen, pBMRemain, &PBarEnd, x, y, , y + 8, , , 8)
    }

    Gdip_DisposeImage(pBMScreen)

    if sPlanterStart = 1 && sPlanterEnd = 1 && sPBarEnd = 1 {
        cx2 := SubStr(PEnd, 1, InStr(PEnd, ",") - 1) + 1, dx2 := SubStr(PBarEnd, 1, InStr(PBarEnd, ",") - 1) + 1
        return (cx2 - x) / (dx2 - x)
    }
    else
        return 0
}

pl_planterTimeUpdate(FieldName, SetStatus := true) {
    global
    local i, full, rotated := false, growTime, progress, expected, first, due

    Loop PlanterRules.Slots {
        i := A_Index
        if PlanterField%i% != FieldName
            continue
        full := PlanterMode = PlanterRules.Automatic ? HarvestFullGrown
            : PlanterMode = PlanterRules.Manual && PlanterHarvestFull%i% = "Full"
        if !full
            continue
        growTime := pl_planterGrowTime(FieldName, PlanterName%i%)
        if growTime = PlanterRules.EmptyTime
            return

        SendInput "{" RotUp " 4}"
        Sleep 200
        expected := 1 - (PlanterHarvestTime%i% - nowUnix()) / growTime
        loop 20 {
            progress := pl_planterDetection()
            if progress > 0 && progress <= 1 {
                if Abs(progress - expected) > 0.10 {
                    first := progress
                    Sleep 2000
                    SendInput "{" RotRight " 2}"
                    Sleep 100
                    progress := pl_planterDetection()
                    SendInput "{" RotLeft " 2}"
                    Sleep 100
                    if progress <= 0 || progress > 1 || Abs(first - progress) > 0.10
                        progress := 0
                    else
                        progress := (first + progress) / 2
                }
                if progress {
                    due := nowUnix() + Round((1 - progress) * growTime)
                    pl_savePlanterSlot(i, {PlanterHarvestTime: due})
                    if SetStatus
                        nm_setStatus("Detected", PlanterName%i% "`nField: " FieldName " - Est. Progress: " Round(progress * 100) "%")
                    break
                }
            }
            Sleep 100
            SendInput "{" ZoomOut "}"
            if A_Index = 10 {
                SendInput "{" RotLeft " 2}"
                rotated := true
            }
        }
        SendInput "{" RotDown " 4}" (rotated ? "{" RotRight " 2}" : "")
        Sleep 500
        return
    }
}

pl_getPlanterSlots() {
    global
    local slots := []

    loop PlanterRules.Slots {
        slots.Push({Index: A_Index, Name: PlanterName%A_Index%, Field: PlanterField%A_Index%, Nectar: PlanterNectar%A_Index%,
            Consumable: PlanterData.Consumables.Has(PlanterName%A_Index%),
            Due: PlanterHarvestTime%A_Index%, Estimate: PlanterEstPercent%A_Index%, Forced: PlanterHarvestNow%A_Index%})
    }

    return slots
}

pl_clearPlanterSlot(index) {
    pl_savePlanterSlot(index, {PlanterName: "None", PlanterField: "None", PlanterNectar: "None",
        PlanterHarvestTime: PlanterRules.EmptyTime, PlanterEstPercent: 0, PlanterHarvestNow: false,
        PlanterGlitter: 0, PlanterGlitterC: false, PlanterHarvestFull: "", MPlanterHold: false, MPlanterSmoking: false})
}

pl_planterGrowTime(field, name) {
    if !PlanterData.Has(field)
        return PlanterRules.EmptyTime

    for planter in PlanterData[field].Types
        if planter.Name = name
            return planter.GrowTime

    return PlanterRules.EmptyTime
}


pl_missingPlanter(name, missing := false) {
    static retryAt := Map()
    if missing
        retryAt[name] := nowUnix() + PlanterRules.MissingRetry
    return retryAt.Get(name, 0) > nowUnix()
}

pl_planterCapacity(slots, reason := "") {
    static ceiling := PlanterRules.Slots, expires := 0
    occupied := 0
    for slot in slots
        occupied += slot.Name != "None"
    if nowUnix() >= expires
        ceiling := PlanterRules.Slots
    maximum := PlanterMode = PlanterRules.Automatic ? MaxAllowedPlanters : PlanterRules.Slots
    if reason {
        ceiling := reason = "Limit" ? occupied : Max(occupied, Min(maximum, ceiling) - 1)
        expires := nowUnix() + PlanterRules.MissingRetry
    }
    return Max(0, Min(maximum, ceiling) - occupied)
}

pl_planterMobField(field) {
    static fields := Map("Rose", true, "Pine Tree", true, "Pumpkin", true, "Cactus", true,
        "Spider", true, "Clover", true, "Strawberry", true, "Mushroom", true, "Bamboo", true,
        "Blue Flower", true, "Pineapple", true)
    return fields.Has(field)
}

pl_planterBeeWait(field) => pl_planterMobField(field) ? Min(20000, Max(0, 60-HiveBees)*1000) : 0

pl_waitForPlanterField(field, placing := true) {
    fullFrames := 0
    loop pl_planterMobField(field) ? 20 : 0 {
        if pl_planterInterrupted(placing)
            return "Interrupted"
        if youDied
            return "Busy"

        bars := nm_HealthDetection()
        if !bars.Length
            break

        fullFrames := bars.Length = 1 && bars[1] = 100 ? fullFrames + 1 : 0
        if fullFrames >= 3 && (pl_planterEButton(true) || (!placing && A_Index = 20))
            break
        if A_Index = 20
            return "Busy"
        Sleep 1000
    }

    return pl_planterInterrupted(placing) ? "Interrupted" : youDied ? "Busy" : ""
}

pl_harvestSlot(slot, waitFull, checkPuff, loot, convert) {
    static misses := Map()
    key := slot.Index
    id := slot.Name "|" slot.Field

    if !misses.Has(key) || misses[key].Id != id
        misses[key] := {Id: id, Count: 0}

    result := pl_tryHarvest(slot, waitFull && !slot.Forced, checkPuff, loot)
    if youDied && (result = "Interrupted" || result = "Failed")
        return "Busy"

    switch result {
    case "Interrupted", "Held", "Busy":
        return result
    case "Growing":
        pl_planterTimeUpdate(slot.Field)
        if pl_getPlanterSlots()[slot.Index].Due <= nowUnix()
            pl_savePlanterSlot(slot.Index, {PlanterHarvestTime: nowUnix() + PlanterRules.ProgressRetry})
        return result
    case "Failed":
        if ++misses[key].Count < PlanterRules.HarvestAttempts {
            if slot.Consumable {
                pl_savePlanterSlot(key, {PlanterHarvestTime: nowUnix() + PlanterRules.ProgressRetry, PlanterHarvestNow: false})
                nm_setStatus("Unconfirmed", slot.Name " in " slot.Field)
            }
            return result
        }
        nm_setStatus("Error", "Cleared " slot.Name " in " slot.Field " after " misses[key].Count " unconfirmed attempts")
    case "Returned":
        nm_setStatus("Found", slot.Name " in inventory")
    case "Harvested":
        nm_IncrementStat("PlantersCollected")
    default:
        return result
    }

    misses.Delete(key)

    if PlanterMode = PlanterRules.Manual
        mp_finishCycle(slot.Index)
    else
        pl_clearPlanterSlot(slot.Index)

    if result = "Failed"
        pl_planterCapacity(pl_getPlanterSlots(), "Failed")
    if result = "Harvested" && !youDied && !pl_planterInterrupted()
        pl_convertPlanterBag(slot.Field, loot, convert)

    return result
}

pl_tryHarvest(slot, waitFull, checkPuff, loot) {
    global SC_E
    label := slot.Name " (" slot.Field ")"

    nm_updateAction("Planters")
    nm_setShiftLock(false)
    nm_Reset(1, pl_planterBeeWait(slot.Field))
    nm_setStatus("Traveling", label)

    if pl_planterInterrupted() || !pl_gotoPlanter(slot.Field)
        return "Interrupted"
    if result := pl_waitForPlanterField(slot.Field, false)
        return result

    if !pl_findPlanter(slot) {
        if youDied || pl_planterInterrupted()
            return "Interrupted"

        nm_setStatus("Checking", "Phantom Planter: " slot.Name)
        return pl_checkReturned(slot, "Returned")
    }

    if pl_planterInterrupted() || youDied
        return "Interrupted"

    if checkPuff {
        nm_setStatus("Checking", label)
        pl_planterTimeUpdate(slot.Field)

        if pl_getPlanterSlots()[slot.Index].Due <= nowUnix() {
            nm_setStatus("Holding", label)
            pl_savePlanterSlot(slot.Index, {MPlanterHold: true})
        }

        return "Held"
    }

    nm_setStatus("Collecting", label)
    if slot.Consumable
        previous := pl_planterMessage(&readOK)

    SendInput "{" SC_E " down}"
    Sleep 100
    SendInput "{" SC_E " up}"

    loop 50 {
        Sleep PlanterRules.PollMs
        if pl_planterEButton(false)
            break
        if A_Index = 50
            return "Failed"
    }

    prompted := pl_planterPrompt(waitFull ? "No" : "Yes", &clicked, PlanterRules.HarvestPromptMs)
    if prompted && waitFull
        return "Growing"
    if !prompted && (clicked || !pl_planterEButton(false) || youDied)
        return "Failed"

    confirmed := prompted
    if !confirmed && slot.Consumable {
        confirmed := readOK && pl_newHarvestMessage(slot.Name, previous, pl_planterMessage())
        if !confirmed
            return "Failed"
    }
    if loot && !youDied && !pl_planterInterrupted()
        pl_collectPlanterLoot(slot.Field)
    return confirmed ? "Harvested" : pl_checkReturned(slot, "Harvested")
}

pl_newHarvestMessage(name, previous, current) {
    for line in StrSplit(current, "`n", "`r") {
        if !line || InStr(previous, line)
            continue
        compact := RegExReplace(line, "\s+", "")
        if RegExMatch(compact, "i)(?:from|harvested|collected)(?:your|the|a)?" name "\b")
            return true
    }

    return false
}

pl_checkReturned(slot, success) {
    if slot.Consumable
        return "Failed"
    if youDied || pl_planterInterrupted() || !ActivateRoblox()
        return "Interrupted"
    if nm_InventorySearch(slot.Name, "up", PlanterRules.InventoryScroll, , , , &unread)
        return success

    return unread ? "Interrupted" : "Failed"
}

pl_collectPlanterLoot(field) {
    static drop_delay := 500
    static loot_path := "
    (
    nm_Walk(7, BackKey, RightKey)
    loop 5 {
        nm_Walk(9, FwdKey)
        nm_Walk(1.5, LeftKey)
        nm_Walk(9, BackKey)
        nm_Walk(1.5, LeftKey)
    }
    )"
    nm_setStatus("Looting", "Planter in " field)
    Sleep drop_delay
    nm_createPath(loot_path)
    KeyWait "F14", PlanterRules.WalkStart
    KeyWait "F14", PlanterRules.WalkTimeout
    nm_endWalk()
}

pl_convertPlanterBag(field, loot, convert) {
    global BackpackPercent
    static full_bag := 95, sidestep_path := "nm_Walk(6.75, RightKey)"

    if BackpackPercent < full_bag || !convert
        return

    if loot && (field = "Cactus" || field = "Sunflower") {
        nm_createPath(sidestep_path)
        KeyWait "F14", PlanterRules.WalkStart
        KeyWait "F14", PlanterRules.WalkTimeout
        nm_endWalk()
    }

    nm_walkFrom(field)
    DisconnectCheck()
    nm_findHiveSlot()
}
