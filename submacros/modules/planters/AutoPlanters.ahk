/*
Natro Macro (https://github.com/NatroTeam/NatroMacro)
Copyright © Natro Team (https://github.com/NatroTeam)

This file is part of Natro Macro. Our source code will always be open and available.

Natro Macro is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation,
either version 3 of the License, or (at your option) any later version.

Natro Macro is distributed in the hope that it will be useful. This does not give you the right to steal sections from our code, distribute it under your own name, then slander the macro.

You should have received a copy of the license along with Natro Macro. If not, please redownload from an official source.
*/

global LastComfortingField, LastRefreshingField, LastSatisfyingField, LastMotivatingField, LastInvigoratingField

ap_planter() {
    global PlanterSS1, PlanterSS2, PlanterSS3

    if PlanterMode != PlanterRules.Automatic || pl_planterInterrupted()
        return

    slots := pl_getPlanterSlots()
    for slot in slots
        pl_savePlanterSlot(slot.Index, {MPlanterHold: false, MPlanterSmoking: false})

    if (PlanterSS1 || PlanterSS2 || PlanterSS3)
        pl_planterSS()

    queue := ap_queueHarvests(slots)
    if !ap_harvestReady(queue) || pl_planterInterrupted()
        return

    if queue.Length
        slots := pl_getPlanterSlots()

    if !pl_planterCapacity(slots)
        return

    if (nectarPercent := ap_getNectarPercent())
        ap_fillSlots(nectarPercent, slots)
}

ap_savePlacedPlanter(index, task, slots) {
    global
    static sync_window_seconds := 600
    local key, slot, item, saved, reduction, now := nowUnix(), due := now+task.Seconds
    local estimate := task.Estimate

    if !AutomaticHarvestInterval && !HarvestFullGrown {
        due := now + Min(task.GrowTime, Round(HarvestInterval*PlanterRules.Hour))
        for slot in slots
            if slot.Name != "None" && !slot.Forced && slot.Due > now
                due := Min(due, slot.Due)
        estimate := Min(PlanterRules.Cap, (due-now)*task.Rate/PlanterRules.SecondsPerPercent)
    }

    pl_savePlanterSlot(index, {PlanterName: task.Name, PlanterField: task.Field, PlanterNectar: task.Nectar,
        PlanterHarvestTime: due, PlanterEstPercent: estimate, PlanterHarvestNow: false,
        PlanterHarvestFull: "", PlanterGlitterC: false, PlanterGlitter: 0, MPlanterHold: false, MPlanterSmoking: false})

    key := "Last" task.Nectar "Field"
    %key% := task.Field
    IniWrite task.Field, PlanterRules.AutoConfig, "Planters", key

    if HarvestFullGrown
        return

    for slot in slots {
        reduction := slot.Due-due
        if slot.Name = "None" || slot.Forced || reduction <= 0 || reduction >= sync_window_seconds
            continue

        if !PlanterData.Has(slot.Field)
            continue

        for item in PlanterData[slot.Field].Types {
            if item.Name != slot.Name
                continue

            saved := Max(0, slot.Estimate-reduction*item.Rate/PlanterRules.SecondsPerPercent)
            pl_savePlanterSlot(slot.Index, {PlanterHarvestTime: due, PlanterEstPercent: saved})

            break
        }
    }
}

ap_queueHarvests(slots) {
    queue := [], now := nowUnix()
    for slot in slots {
        if slot.Name = "None" || !PlanterData.Has(slot.Field)
            continue
        if slot.Forced || slot.Due <= now
            queue.Push(slot)
    }
    return queue
}

ap_harvestReady(queue) {
    for slot in queue {
        if pl_planterInterrupted()
            return false
        if pl_harvestSlot(slot, HarvestFullGrown, false, GatherPlanterLoot, ConvertFullBagHarvest) = "Interrupted"
            return false
    }
    return true
}

ap_blockedChoices(slots) {
    blocked := Map(), blocked.CaseSense := false

    for slot in slots {
        if slot.Name = "None"
            continue

        blocked[slot.Field] := blocked[slot.Name] := true
    }
    return blocked
}

ap_fillSlots(nectarPercent, slots) {
    static skipped := Map()
    blocked := ap_blockedChoices(slots), free := []
    for slot in slots
        if slot.Name = "None"
            free.Push(slot.Index)
    for name in planternames
        if pl_missingPlanter(name)
            blocked[name] := true

    available := pl_planterCapacity(slots)
    atField := ""
    pending := [], unconfirmed := 0
    loop PlanterRules.PlacementAttempts {
        if available <= 0 || pl_planterInterrupted()
            return

        if !pending.Length {
            pending := ap_plan(nectarPercent, slots, blocked, available, skipped)
            if !pending.Length
                return
        }

        task := pending.RemoveAt(1)
        result := pl_placePlanter(task, task.Field = atField)
        atField := ""

        if result = "Placed" || result = "Disconnected" {
            ap_savePlacedPlanter(free.RemoveAt(1), task, slots)
            if result = "Disconnected"
                return
            slots := pl_getPlanterSlots()
            blocked[task.Field] := blocked[task.Name] := true
            if skipped.Has(task.Nectar)
                skipped.Delete(task.Nectar)
            for nectar, count in skipped
                skipped[nectar] := count+1
            available--
            continue
        }

        if result = "Interrupted" || result = "Limit" || (result = "Unconfirmed" && ++unconfirmed >= PlanterRules.Slots)
            return

        if result != "Missing"
            blocked[task.Field] := true
        if result != "Busy"
            blocked[task.Name] := true
        pending := []
        if result = "Missing" {
            atField := task.Field
            for item in PlanterData[atField].Types {
                name := item.Name
                if blocked.Has(name) || !%name%Check
                    continue
                seconds := HarvestFullGrown ? item.GrowTime : Min(item.GrowTime, task.Seconds)
                estimate := Min(PlanterRules.Cap, seconds * item.Rate / PlanterRules.SecondsPerPercent)
                pending.Push({Name: name, Field: atField, Nectar: task.Nectar, Rate: item.Rate,
                    GrowTime: item.GrowTime, Seconds: seconds, Estimate: estimate})
                break
            }
        }
    }
}

ap_plan(nectarPercent, slots, blocked, limit, skipped := Map()) {
    if HarvestFullGrown || !AutomaticHarvestInterval
        return ap_planCycle(nectarPercent, slots, blocked, limit, skipped)

    ; compare same prios
    best := [], best_loss := []
    for hours in PlanterRules.AutoHours {
        cycle := Round(hours*PlanterRules.Hour)
        tasks := ap_planCycle(nectarPercent, slots, blocked, limit, skipped, cycle, best_loss)
        if tasks.Length
            best := tasks
    }

    return best
}

ap_planCycle(nectarPercent, slots, blocked, limit, skipped, cycle := 0, best_loss?) {
    global HarvestFullGrown, AutomaticHarvestInterval, HarvestInterval, MaxAllowedPlanters
    global GatherFieldSipping, GotoPlanterField, CurrentField, planternames, nectarnames
    types := Map(), needs := [], now := nowUnix(), cap := PlanterRules.Cap, unit := PlanterRules.SecondsPerPercent
    tied := true, loss := []

    if limit <= 0
        return []

    ; Stage 1 - Set the time used to compare plans. Fixed intervals sync to the earliest upcoming harvest.
    ; Auto looks one minimum cycle past harvest so nectar must last until the next refill.
    fixed := !HarvestFullGrown && !AutomaticHarvestInterval

    if fixed && (!IsNumber(HarvestInterval) || HarvestInterval <= 0)
        return []
        
    projectedSeconds := fixed ? Round(HarvestInterval*PlanterRules.Hour) : 0

    if cycle > 0 
        projectedSeconds := cycle + PlanterRules.CoverageSeconds

    if fixed {
        for slot in slots
            if slot.Name != "None" && !slot.Forced && slot.Due > now
                projectedSeconds := Min(projectedSeconds, slot.Due-now)
    }

    ; Stage 2 
    ; Give each available planter type one bit so overlapping choices are easy to reject.
    for index, name in planternames
        if !blocked.Has(name) && %name%Check
            types[name] := 1 << (index-1)

    ; Stage 3 
    ; Work through nectar priorities, accounting for pending harvests before estimating new yields.
    loop nectarnames.Length {
        rank := A_Index
        name := n%rank%priority

        if name = "None"
            break

        if !nectarPercent.Has(name)
            continue

        need := {Minimum: n%rank%minPercent, Current: nectarPercent[name],
            Last: Last%name%Field, Events: [], Choices: []}
        for slot in slots {
            if slot.Name = "None" || slot.Nectar != name
                continue
            need.Events.Push({Seconds: Max(0, slot.Due-now), Estimate: slot.Estimate})
        }

        ; Sipping restricts this nectar to the gather field even when that field is not enabled which i think is the intended behaviour.
        sipping := GatherFieldSipping && !GotoPlanterField && name = pl_fieldNectar(CurrentField)
        for field, data in PlanterData {
            if data.Nectar != name || blocked.Has(field) || (sipping && field != CurrentField)
                continue

            key := StrReplace(field, " ")

            if !sipping && !%key%FieldCheck
                continue

            for item in data.Types {

                if !types.Has(item.Name)
                    continue

                seconds := fixed ? Min(projectedSeconds, item.GrowTime) : item.GrowTime

                if cycle > 0
                    seconds := Min(cycle, item.GrowTime)

                estimate := Min(cap, seconds * item.Rate / unit)
                projectedSeconds := Max(projectedSeconds, seconds)
                need.Choices.Push({Name: item.Name, Field: field, Nectar: name, Bit: types[item.Name],
                    Seconds: seconds, GrowTime: item.GrowTime, Rate: item.Rate, Estimate: estimate, Repeat: field = need.Last})
            }
        }

        ; Stage 4
        ; Count missed placements while this nectar is available and has no pending harvest
        ; Waiting earns a tie break after one round per, even when the minimum is already met
        if !need.Choices.Length || need.Events.Length {
            if skipped.Has(name)
                skipped.Delete(name)
            if !need.Choices.Length
                continue
        }

        need.Credit := 0
        if !need.Events.Length {
            skipped[name] := skipped.Get(name, 0)
            need.Credit := Max(0, skipped[name] - rank*MaxAllowedPlanters + 1)
        }
        needs.Push(need)
    }

    boundary := {Seconds: projectedSeconds, Estimate: 0}
    states := Map(0, {Tasks: [], Credit: 0, Reserve: 0, Repeats: 0})
    for rank, need in needs {
        ; Stage 5
        ; Build combinations for this nectar. Only extend groups made before the current
        ; field was added because two planters cant share a field.
        groups := [{Tasks: [], Mask: 0, Repeats: 0}]
        previous := ""
        for task in need.Choices {
            if task.Field != previous {
                count := groups.Length
                previous := task.Field
            }

            loop count {
                group := groups[A_Index]

                if group.Mask & task.Bit || group.Tasks.Length >= limit
                    continue

                tasks := group.Tasks.Clone()
                tasks.Push(task)
                groups.Push({Tasks: tasks, Mask: group.Mask | task.Bit, Repeats: group.Repeats+task.Repeat})
            }
        }

        ; Stage 6 
        ; Replay harvests in time order, applying decay between them and capping each yield.
        ; Keep the best field sets for each set of planters.
        options := Map()
        for group in groups {
            events := need.Events.Clone()
            events.Push(group.Tasks*)
            events.Push(boundary)
            level := need.Current, elapsed := 0, missed := 0

            while events.Length {
                index := 1

                for key, event in events
                    if event.Seconds < events[index].Seconds
                        index := key

                event := events.RemoveAt(index)

                if event.Seconds > projectedSeconds
                    break

                span := event.Seconds-elapsed
                if cycle > 0 && need.Minimum > 0
                    missed += Max(0, span-Max(0, level-need.Minimum)*unit)
                level := Min(cap, Max(0, level-span/unit)+event.Estimate)
                elapsed := event.Seconds
            }

            group.Deficit := Max(0, need.Minimum-level)
            ; Normalize downtime to seconds per day. The ending deficit is tiebreaker.
            if cycle > 0
                group.Deficit += Round(missed/projectedSeconds*PlanterRules.DaySeconds)*(cap+1)

            ; Squaring the gap to the cap penalizes large shortfalls more heavily.
            group.Reserve := (cap-level)**2
            best := options.Get(group.Mask, false)

            if !best || group.Deficit < best.Deficit || (group.Deficit = best.Deficit &&
                (group.Repeats < best.Repeats || (group.Repeats = best.Repeats && group.Reserve < best.Reserve)))
                options[group.Mask] := group
        }

        ; Stage 7
        ; Combine compatible choices across nectars, keeping only
        ; plans with the smallest deficit at this priority to prevent lower
        ; prios from overriding it.
        best_deficit := cycle > 0 ? (PlanterRules.DaySeconds+1)*(cap+1) : cap
        next_states := Map()
        for used, state in states {
            for mask, option in options {

                if used & mask || state.Tasks.Length+option.Tasks.Length > limit
                    continue

                if option.Deficit > best_deficit
                    continue

                if option.Deficit < best_deficit {
                    best_deficit := option.Deficit
                    next_states.Clear()
                }

                key := used | mask
                ; count wait for each nectar
                credit := state.Credit + (mask ? need.Credit : 0)
                reserve := state.Reserve+option.Reserve
                repeats := state.Repeats+option.Repeats
                best := next_states.Get(key, false)

                if best && (credit < best.Credit || (credit = best.Credit &&
                    (repeats > best.Repeats || (repeats = best.Repeats && reserve >= best.Reserve))))
                    continue
                    
                tasks := state.Tasks.Clone()
                tasks.Push(option.Tasks*)
                next_states[key] := {Tasks: tasks, Credit: credit, Reserve: reserve, Repeats: repeats}
            }
        }

        if cycle > 0 {
            ; A worse result at the first differing priority cannot be rescued by later ones.
            if tied && best_loss.Length {
                if best_deficit > best_loss[rank]
                    return []
                tied := best_deficit = best_loss[rank]
            }
            loss.Push(best_deficit)
        }
        states := next_states
    }

    if cycle > 0 {
        if tied && best_loss.Length
            return []
        best_loss.Length := 0
        best_loss.Push(loss*)
    }

    ; Stage 8 
    ; All surviving plans tie on every minimum. Prefer filled slots, then overdue
    ; nectars, fewer repeated fields and finally smaller gaps to the cap.
    best := false
    for mask, state in states {
        if !best || state.Tasks.Length > best.Tasks.Length {
            best := state
            continue
        }
        if state.Tasks.Length < best.Tasks.Length
            continue

        if state.Credit > best.Credit || (state.Credit = best.Credit &&
            (state.Repeats < best.Repeats || (state.Repeats = best.Repeats && state.Reserve < best.Reserve)))
            best := state
    }
    
    return best.Tasks
}

ap_getNectarPercent(nectar?) {
    global windowX, windowY, windowWidth, windowHeight
    static bar_height := 38, rgb_mask := 0xFFFFFF, pixel_bytes := 4
    static bar_top := 30, strip_width := 861, strip_height := 121, read_only := 1
    static colors := Map(0x7E9EB3, "Comforting"
    , 0x937DB3, "Motivating"
    , 0xB398A7, "Satisfying"
    , 0x78B375, "Refreshing"
    , 0xB35951, "Invigorating")

    if !(hwnd := GetRobloxHWND()) || !GetRobloxClientPos(hwnd)
        return false

    top := GetYOffset(hwnd) + bar_top
    width := Min(strip_width, windowWidth), height := Min(strip_height, windowHeight-top)

    pBMHaystack := Gdip_BitmapFromScreen(windowX "|" (windowY+top) "|" width "|" height)
    Gdip_LockBits(pBMHaystack, 0, 0, width, height, &stride, &scan, &data, read_only)

    nectarPercent := Map()
    for color, name in colors
        nectarPercent[name] := 0

    col := 0, ptr := scan, previous := -1, run := 0
    loop width * height {
        if Mod(A_Index - 1, height) = 0 {
            ptr := scan + col * pixel_bytes
            previous := -1, run := 0
            col += 1
        }
        color := NumGet(ptr, "UInt") & rgb_mask
        ptr += stride
        run := color = previous ? run + 1 : 1
        previous := color

        if colors.Has(color) {
            name := colors[color]
            nectarPercent[name] := Max(nectarPercent[name], Min(run, bar_height))
        }
    }

    Gdip_UnlockBits(pBMHaystack, &data)
    Gdip_DisposeImage(pBMHaystack)

    for name, pixels in nectarPercent
        nectarPercent[name] := pixels * PlanterRules.Cap / bar_height

    return IsSet(nectar) ? nectarPercent.Get(nectar, 0) : nectarPercent
}
