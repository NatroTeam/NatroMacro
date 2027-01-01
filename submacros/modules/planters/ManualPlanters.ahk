/*
Natro Macro (https://github.com/NatroTeam/NatroMacro)
Copyright © Natro Team (https://github.com/NatroTeam)

This file is part of Natro Macro. Our source code will always be open and available.

Natro Macro is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation,
either version 3 of the License, or (at your option) any later version.

Natro Macro is distributed in the hope that it will be useful. This does not give you the right to steal sections from our code, distribute it under your own name, then slander the macro.

You should have received a copy of the license along with Natro Macro. If not, please redownload from an official source.
*/

mp_planter() {
    global
    local empty, remaining, failed := Map(), slot, waitFull, checkPuff, result, i
    static passes := 2, glitter_cooldown := 900

    if PlanterMode != PlanterRules.Manual || pl_planterInterrupted()
        return

    if PlanterSS1 || PlanterSS2 || PlanterSS3
        pl_planterSS()

    ; The second pass fills slots freed by harvesting on the first.
    loop passes {
        for i, slot in pl_getPlanterSlots() {
            if !MSlot%i%Cycle1Field || failed.Has(i)
                continue

            empty := slot.Field = "None"
            if empty
                pl_savePlanterSlot(i, {PlanterHarvestNow: false})

            if empty || !MPuffModeA || !MPuffMode%i% || PlanterHarvestNow%i%
                pl_savePlanterSlot(i, {MPlanterHold: false, MPlanterSmoking: false})

            if PlanterHarvestTime%i% >= PlanterRules.EmptyTime {
                if !pl_planterCapacity(pl_getPlanterSlots())
                    continue

                switch mp_plantPlanter(i) {
                    case "Interrupted":
                        return
                    case "Limit", "Busy", "Missing", "Unconfirmed":
                        failed[i] := true
                }
                continue
            }

            if empty || MPlanterHold%i% || PlanterName%i% = "None"
                continue

            if nowUnix() >= PlanterHarvestTime%i% {
                if pl_planterInterrupted()
                    return
                waitFull := PlanterHarvestFull%i% = "Full"
                checkPuff := MPuffModeA && MPuffMode%i% && !slot.Forced
                result := pl_harvestSlot(slot, waitFull, checkPuff, MGatherPlanterLoot, MConvertFullBagHarvest)
                if result = "Interrupted"
                    return
                if result != "Harvested" && result != "Returned"
                    failed[i] := true
                continue
            }

            if PlanterHarvestFull%i% != "Full" || !PlanterGlitterC%i% || PlanterGlitter%i%
                continue

            remaining := PlanterHarvestTime%i% - nowUnix()
            if nowUnix() - LastGlitter >= glitter_cooldown && remaining >= Round(pl_planterGrowTime(PlanterField%i%, PlanterName%i%) / 2)
                mp_useGlitter(i)
        }
    }
}

mp_cycle(i) {
    global
    local cycle := PlanterManualCycle%i%, name := MSlot%i%Cycle%cycle%Planter
    return {Field: MSlot%i%Cycle%cycle%Field, Name: StrReplace(name, " ") (name = "Planter Of Plenty" ? "" : "Planter"),
        Glitter: MSlot%i%Cycle%cycle%Glitter, Harvest: MSlot%i%Cycle%cycle%AutoFull}
}

mp_nextCycle(i) {
    global
    PlanterManualCycle%i% := Mod(PlanterManualCycle%i%, MSlot%i%MaxCycle) + 1
    mp_UpdateCycles()
}

mp_plantPlanter(i) {
    global
    local task, due, grow_time, result, fieldBusy, typeBusy
    static intervals := Map("30 mins", 0.5, "1 hour", 1, "2 hours", 2, "3 hours", 3, "4 hours", 4, "5 hours", 5, "6 hours", 6)
    static sync_window := 300, glitter_cooldown := 900

    loop MSlot%i%MaxCycle {
        task := mp_cycle(i)
        fieldBusy := PlanterField1 = task.Field || PlanterField2 = task.Field || PlanterField3 = task.Field
        typeBusy := PlanterName1 = task.Name || PlanterName2 = task.Name || PlanterName3 = task.Name
        if !fieldBusy && !typeBusy && !pl_missingPlanter(task.Name)
            break

        mp_nextCycle(i)
        if A_Index = MSlot%i%MaxCycle
            return "Busy"
    }

    grow_time := pl_planterGrowTime(task.Field, task.Name)
    if grow_time = PlanterRules.EmptyTime
        return "Missing"

    result := pl_placePlanter(task)
    if result != "Placed" && result != "Disconnected"
        return result

    due := nowUnix() + grow_time
    if task.Harvest != "Full" {
        due := nowUnix() + Integer(PlanterRules.Hour * intervals[MHarvestInterval])
        loop PlanterRules.Slots
            if PlanterHarvestTime%A_Index% < due && PlanterHarvestTime%A_Index% > due - sync_window
                due := PlanterHarvestTime%A_Index%
    }

    pl_savePlanterSlot(i, {PlanterName: task.Name, PlanterField: task.Field, PlanterNectar: pl_fieldNectar(task.Field),
        PlanterGlitterC: task.Glitter, PlanterGlitter: 0, PlanterHarvestFull: task.Harvest, PlanterHarvestTime: due})

    if result = "Disconnected"
        return "Interrupted"

    if task.Glitter && nowUnix() - LastGlitter >= glitter_cooldown
        mp_useGlitter(i, true)

    return result
}

mp_useGlitter(i, at_field := false) {
    global
    local pos, arrived, now, due, field := PlanterField%i%
    static remaining_factor := 0.75, drag_speed := 5, boost_checks := 10

    if nm_fieldBoostCheck(field)
        return 0

    nm_setShiftLock(false)
    if !at_field {
        nm_Reset(1, pl_planterBeeWait(field))
        nm_OpenMenu("itemmenu")
        nm_setStatus("Traveling", "Glitter: " PlanterName%i% " (" field ")")
        if !pl_gotoPlanter(field, false) {
            nm_endWalk()
            return 0
        }
    }

    pos := nm_InventorySearch("glitter", "down", 30, "up")
    if !at_field {
        arrived := KeyWait("F14", PlanterRules.WalkTimeout)
        nm_endWalk()
        if !arrived
            return 0
    }

    if !pos {
        nm_setStatus("Missing", "Glitter")
        return 0
    }

    if pl_waitForPlanterField(field) || !ActivateRoblox() || !GetRobloxClientPos()
        return 0

    MouseClickDrag "Left", windowX + pos[1], windowY + pos[2], windowX + windowWidth // 2, windowY + windowHeight // 2, drag_speed
    now := LastGlitter := nowUnix()
    IniWrite LastGlitter, PlanterRules.AutoConfig, "Boost", "LastGlitter"
    pl_savePlanterSlot(i, {PlanterGlitter: now})
    loop boost_checks {
        Sleep PlanterRules.FrameMs
        if nm_fieldBoostCheck(field)
            break
        if A_Index = boost_checks {
            nm_setStatus("Unconfirmed", "Glitter: " field)
            return 0
        }
    }

    nm_setStatus("Boosted", "Glitter: " PlanterName%i%)
    due := now + Integer((PlanterHarvestTime%i% - now) * remaining_factor)
    pl_savePlanterSlot(i, {PlanterHarvestTime: due})
}

mp_finishCycle(i) {
    global
    local task := mp_cycle(i)
    if task.Name = PlanterName%i% && task.Field = PlanterField%i%
        mp_nextCycle(i)

    pl_clearPlanterSlot(i)
}
