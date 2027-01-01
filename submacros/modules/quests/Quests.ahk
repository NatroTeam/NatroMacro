/*
Natro Macro (https://github.com/NatroTeam/NatroMacro)
Copyright © Natro Team (https://github.com/NatroTeam)

This file is part of Natro Macro. Our source code will always be open and available.

Natro Macro is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation,
either version 3 of the License, or (at your option) any later version.

Natro Macro is distributed in the hope that it will be useful. This does not give you the right to steal sections from our code, distribute it under your own name, then slander the macro.

You should have received a copy of the license along with Natro Macro. If not, please redownload from an official source.
*/


qs_questSearch(QuestGiver, interruptible := false, &missing?) {
    global OCREngine, windowX, windowY, windowWidth, windowHeight

    missing := seen := false
    giver := StrTitle(Trim(QuestGiver))

    switch giver {
        case "Black", "Brown", "Polar":
            giverHeading := giver " Bear"
        case "Bucko", "Riley", "Honey":
            giverHeading := giver " Bee"
        default:
            return 0
    }

    if !(hwnd := GetRobloxHWND())
        return 0

    if !nm_OpenMenu("questlog")
        return 0

    ActivateRoblox()
    origin := GetYOffset(hwnd) + 150

    if !GetRobloxClientPos(hwnd) || windowHeight <= origin + 50
        return 0

    previous := screen := quest := 0
    expanded := false

    loop {
        if (interruptible && qs_questInterrupted()) || !GetRobloxClientPos(hwnd)
            break

        if !previous {
            start := A_Index
            MouseMove windowX + 30, windowY + origin + 20 ; not on "Always Pin", its tooltip covers the quests
            Loop 100 {
                SendInput "{WheelUp}"
                Sleep 25
            }
            Sleep 200
        }

        width := Min(windowWidth, 512)
        height := windowHeight - origin
        if width < 100 || height <= 50
            break

        screen := Gdip_BitmapFromScreen(windowX "|" windowY + origin "|" width "|" height)
        if screen <= 1
            break

        strip := Gdip_CloneBitmapArea(screen, 30, 30, 60, Min(400, height - 30))
        if !strip
            break

        atEnd := previous && Gdip_ImageSearch(strip, previous, , , , , , 60) = 1 ; quests that are ready to turn in blink so more variation .
        if previous
            Gdip_DisposeImage(previous)
        previous := strip

        try lines := OCREngine.ReadFromGpBitmap(screen).Lines
        catch as e {
            nm_setStatus("Error", e.Message)
            break
        }

        for line in lines {
            title := RegExReplace(Trim(line.Text), "\s+[Oo0]$")
            if InStr(title, giverHeading) != 1
                continue

            separator := InStr(title, ":")
            if !(separator && Trim(SubStr(title, 1, separator - 1)) = giverHeading)
                && !(giver = "Honey" && RegExMatch(title, "i)^Honey Bee['\x{2019}]s Honey Hunt$"))
                continue

            if !RegExMatch(title, "i)^\w+ (Bear|Bee).?s\b") 
                seen := true
            y := Ceil(line.Y + line.Height)
            candidate := {Giver: giver, Title: title, X: line.X, Y: origin + y}
            if qs_findQuestBounds(candidate, screen, y, line.Height, atEnd, &collapsed) {
                candidate.Rows := qs_questRows(candidate)
                quest := candidate
                break 2
            }
            if collapsed && !expanded && WinActive("ahk_id " hwnd) {
                MouseMove windowX + Round(line.X + line.Width / 2), windowY + origin + Round(line.Y + line.Height / 2)
                Sleep 100
                Click
                Sleep 300
                expanded := true
                Gdip_DisposeImage(previous)
                Gdip_DisposeImage(screen)
                previous := screen := 0
                continue 2
            }
        }

        if A_Index - start >= 69 && !atEnd
            break

        if atEnd {
            missing := !seen
            break
        }

        Gdip_DisposeImage(screen)
        screen := 0
        MouseMove windowX + 30, windowY + origin + 20 
        SendInput "{WheelDown}"
        Sleep 500
    }

    if screen > 1
        Gdip_DisposeImage(screen)
    if previous
        Gdip_DisposeImage(previous)

    return quest
}

qs_findQuestBounds(quest, screen, y, titleHeight, atEnd, &collapsed?) {
    static readOnly := 1
    collapsed := false

    Gdip_GetImageDimensions(screen, &width, &height)
    margin := Max(1, Floor(titleHeight / 5))
    
    if y < 0 || y >= height || margin >= width || titleHeight <= 0
        return false
    if Gdip_LockBits(screen, 0, 0, width, height, &stride, &scan0, &data, readOnly)
        return false

    edge := scan0 + margin * 4
    top := y
    limit := Min(height, y + Ceil(titleHeight * 2) + 1)

    while top < limit && !qs_questBlue(edge + top * stride) {
        argb := NumGet(edge + top * stride, "UInt")
        if Abs(((argb >> 16) & 255) - 109) + Abs(((argb >> 8) & 255) - 147) + Abs((argb & 255) - 170) <= 36 {
            mid := y - Ceil(titleHeight / 2)
            collapsed := mid >= 0 && qs_questHeadingBelow(edge + mid * stride, stride, 1)
            Gdip_UnlockBits(screen, &data)
            return false
        }
        top++
    }

    if top = limit {
        Gdip_UnlockBits(screen, &data)
        return false
    }

    panelWidth := Max(margin, Floor(quest.X))
    first := scan0 + top * stride
    while panelWidth < width && qs_questBlue(first + panelWidth * 4)
        panelWidth++

    bottom := top
    while bottom < height && qs_questBlue(edge + bottom * stride)
        bottom++

    valid := panelWidth > quest.X && panelWidth < width
        && bottom - top >= titleHeight && bottom < height
        && qs_questBlue(scan0 + (bottom - 1) * stride + (panelWidth // 2) * 4)
        && (atEnd || qs_questHeadingBelow(edge + bottom * stride, stride, Min(height - bottom, Ceil(titleHeight * 2))))

    Gdip_UnlockBits(screen, &data)
    if !valid
        return false

    quest.Top := quest.Y + top - y
    quest.Width := panelWidth
    quest.Height := bottom - top
    return true
}

qs_questBlue(ptr) {
    argb := NumGet(ptr, "UInt")
    return Abs(((argb >> 16) & 255) - 150) + Abs(((argb >> 8) & 255) - 195) + Abs((argb & 255) - 222) <= 36
}

qs_questHeadingBelow(ptr, stride, rows) {
    Loop rows {
        argb := NumGet(ptr, "UInt")
        if ((argb >> 16) & 255) >= 215 && ((argb >> 8) & 255) >= 230 && (argb & 255) >= 235
            return true
        if Abs(((argb >> 16) & 255) - 66) + Abs(((argb >> 8) & 255) - 194) + Abs((argb & 255) - 98) <= 48 ; Beesmas quest, two shades of green
            return true
        ptr += stride
    }
    return false
}

qs_questBarRed(ptr, stride, width) {
    static red := 0xF46C55
    loop width {
        if (NumGet(ptr, "UInt") & 0xFFFFFF) = red && (NumGet(ptr + stride, "UInt") & 0xFFFFFF) = red
            return true
        ptr -= 4
    }
    return false
}

qs_questProgress(quest) {
    static readOnly := 1
    global OCREngine, windowX, windowY, windowWidth, windowHeight

    if !IsObject(quest)
        return false

    quest.Complete := false

    if !GetRobloxClientPos()
        return false

    width := quest.Width
    height := quest.Height

    if width < 4 || height <= 0 || quest.Top < 0 || width > windowWidth || quest.Top + height > windowHeight
        return false

    crop := Gdip_BitmapFromScreen(windowX "|" windowY + quest.Top "|" width "|" height)
    if crop <= 1
        return false

    bars := []
    try {
        if Gdip_LockBits(crop, 0, 0, width, height, &stride, &scan0, &data, readOnly)
            return false

        try {
            middle := (width // 2) * 4
            gap := NumGet(scan0 + middle, "UInt") & 0xFFFFFF
            top := -1
            Loop height {
                y := A_Index - 1
                pixel := NumGet(scan0 + y * stride + middle, "UInt") & 0xFFFFFF
                if pixel != gap {
                    if top < 0
                        top := y
                } else if top >= 0 {
                    if y - top < 2
                        return false
                    row := scan0 + ((top + y - 2) // 2) * stride
                    red := qs_questBarRed(row + (width - 1) * 4, stride, width)
                    bars.Push({Top: top, Bottom: y, Text: "", Red: red})
                    top := -1
                }
            }
            if top >= 0 || !bars.Length
                return false
        } finally {
            Gdip_UnlockBits(crop, &data)
        }

        result := OCREngine.ReadFromGpBitmap(crop)
        for line in result.Lines {
            center := line.Y + line.Height / 2
            for bar in bars {
                if center >= bar.Top && center < bar.Bottom {
                    bar.Text .= " " line.Text
                    break
                }
            }
        }
    } catch as err {
        nm_setStatus("Error", err.Message)
        return false
    } finally {
        Gdip_DisposeImage(crop)
    }

    expected := quest.Rows.Length
    if expected && expected != bars.Length
        return false

    unfinished := []
    readable := false
    for index, bar in bars {
        if Trim(bar.Text) || (expected && bar.Red)
            readable := true
        else if !expected
            return false

        bar.Done := !bar.Red && !!RegExMatch(bar.Text, "i)\bComplete(\s*!|\w?\W*($|Talk\b))")
        if !bar.Done
            unfinished.Push(index)
    }

    if !readable
        return false

    quest.Bars := bars
    quest.Complete := !unfinished.Length
    return unfinished.Length ? unfinished : true
}


qs_questRows(quest) {
    global PolarBear, BlackBear, BuckoBee, RileyBee
    static maps := Map("Polar", PolarBear, "Black", BlackBear, "Bucko", BuckoBee, "Riley", RileyBee)

    title := RegExReplace(SubStr(quest.Title, InStr(quest.Title, ":") + 1), "[^a-zA-Z]")

    if maps.Has(quest.Giver) {
        for key, entries in maps[quest.Giver]
            if InStr(title, RegExReplace(key, "[^a-zA-Z]")) = 1 ; "High Protein" has another word after it
                return entries
    }
    return []
}

qs_questObjectives(quest, progress) {
    actions := [], colors := []
    if !(progress is Array) || !quest.HasOwnProp("Bars")
        return actions

    if quest.Rows.Length {
        for row in quest.Rows {
            if !quest.Bars[row[1]].Done
                actions.Push({Slot: row[1], Action: row[2], Target: row[3]})
        }
    } else {
        for slot in progress {
            target := qs_questTextField(quest.Bars[slot].Text)
            if quest.Giver = "Brown" && (!target || target = "Any") ; the edge of the bar can cover the field name
                target := qs_questTitleField(quest, slot) || target
            if !target
                continue
            task := {Slot: slot, Action: "Collect", Target: target}
            if quest.Giver = "Brown" && (target = "Red" || target = "Blue" || target = "White")
                colors.Push(task)
            else
                actions.Push(task)
        }
        actions.Push(colors*)
    }
    return actions
}

qs_questPetal(quest := ActiveQuest, slot := QuestGatherFieldSlot) {
    if !IsSet(quest) || !quest || !quest.Bars.Has(slot)
        return false
    for row in quest.Rows
        if row[1] = slot && row.Length >= 4 && row[4] = "Petal"
            return true
    return !!RegExMatch(quest.Bars[slot].Text, "i)\b(?:bloom\s+)?petals?\b")
}

qs_questTextField(text) {
    global FieldNameList
    text := Trim(RegExReplace(text, "\s+", " "))
    for field in FieldNameList {
        if RegExMatch(text, "i)\b" field "\s+(Field|Patch|Forest)\b")
            return field
    }
    if RegExMatch(text, "i)\b(Red|Blue|White) Pollen\b", &color)
        return StrTitle(color[1])
    if RegExMatch(text, "i)\bbloom\s+petals?\b")
        return "Any"
    if RegExMatch(text, "i)\b(Pollen|Honey Tokens)\b") && !InStr(text, " from ")
        return "Any"
    return ""
}

qs_questTitleField(quest, slot) {
    ; This function should almost never run, it is a complete doomsday switch.
    ; This runs if ocr fails on brown.
    global FieldNameList
    static short := Map("Red","Red", "Blue","Blue", "White","White", "Bluf","Blue Flower", "Pinap","Pineapple")

    names := StrSplit(RegExReplace(quest.Title, "i)^.*?:\s*(Solo\W+)?"), "-", " ")
    if names.Length != quest.Bars.Length || StrLen(names[slot]) < 3
        return ""

    if short.Has(names[slot])
        return short[names[slot]]

    for field in FieldNameList
        if InStr(field, names[slot]) = 1
            return field

    return ""
}

qs_questField(target) {
    global HiveBees, FieldDefault
    static choices := Map("Red", [[35,"Pepper"], [15,"Rose"], [5,"Strawberry"], [0,"Mushroom"]]
        , "Blue", [[15,"Pine Tree"], [5,"Bamboo"], [0,"Blue Flower"]]
        , "White", [[10,"Pineapple"], [5,"Spider"], [0,"Sunflower"]])
    static gates := Map("Spider",5, "Strawberry",5, "Bamboo",5, "Pineapple",10, "Stump",10
        , "Cactus",15, "Pumpkin",15, "Pine Tree",15, "Rose",15, "Mountain Top",25, "Coconut",35, "Pepper",35)

    field := target
    for option in choices.Get(target, []) {
        if HiveBees >= option[1] {
            field := option[2]
            break
        }
    }
    return FieldDefault.Has(field) && HiveBees >= gates.Get(field, 0) ? field : ""
}

qs_questStatus(quest) {
    global MainGui
    static previous := Map()
    key := quest.Giver "QuestProgress"
    if quest.Giver = "Honey"
        message := "Honey Hunt: " (quest.Complete ? "Complete" : "Incomplete")
    else {
        labels := Map()
        for row in quest.Rows
            labels[row[1]] := row[2] " " row[3]
        message := quest.Title
        for index, bar in quest.Bars {
            label := labels.Get(index, "")
            if !label
                label := qs_questTextField(bar.Text) || qs_questTitleField(quest, index) || "Objective " index
            message .= "|" label ": " (bar.Done ? "Complete" : "Incomplete")
        }
    }
    if previous.Get(key, "") = message
        return
    IniWrite message, "settings\nm_config.ini", "Quests", key
    MainGui[key].Text := StrReplace(message, "|", chr(10))
    previous[key] := message
}

qs_questInterrupted() => nm_NightInterrupt() || nm_MondoInterrupt() || nm_GatherBoostInterrupt()

qs_questMobs(giver := "", target := "") {
    global QuestLadybugs, QuestRhinoBeetles, QuestSpider, QuestMantis, QuestScorpions, QuestWerewolf
    global BuckoRhinoBeetles, BuckoMantis, RileyLadybugs, RileyScorpions, RileyAll
    global LastBugrunLadybugs, LastBugrunRhinoBeetles, LastBugrunSpider, LastBugrunMantis, LastBugrunScorpions, LastBugrunWerewolf
    static timers := Map("Ladybugs", [330,0], "RhinoBeetles", [330,0], "Spider", [1830,5]
        , "Mantis", [1230,10], "Scorpions", [1230,15], "Werewolf", [3630,15])

    if !target {
        if !giver || giver = "Polar"
            QuestLadybugs := QuestRhinoBeetles := QuestSpider := QuestMantis := QuestScorpions := QuestWerewolf := false
        if !giver || giver = "Bucko"
            BuckoRhinoBeetles := BuckoMantis := false
        if !giver || giver = "Riley"
            RileyLadybugs := RileyScorpions := RileyAll := false
        return false
    }

    prefix := giver = "Polar" ? "Quest" : giver
    ready := false
    for mob, timer in timers {
        if (target != "All" && target != mob) || HiveBees < timer[2]
            continue
        %prefix%%target% := true
        delay := Floor(timer[1] * (1 - (MonsterRespawnTime ? MonsterRespawnTime : 0) * 0.01))
        if nowUnix() - LastBugrun%mob% > delay
            ready := true
    }
    return ready
}

qs_questBoosterReady(color) {
    global LastBlueBoost, LastRedBoost, LastMountainBoost, LastCoconutDis
    coconut := BoostChaserCheck && CoconutBoosterCheck && CoconutDisCheck ? LastCoconutDis : 0
    last := Max(LastBlueBoost, LastRedBoost, LastMountainBoost, coconut)
    return HiveBees >= (color = "Blue" ? 4 : 5) && nowUnix() - Last%color%Boost > 2700
        && nowUnix() - last > FieldBoosterMins * 60
}

qs_questExecute(task) {
    global QuestAnt, QuestGatherField, QuestGatherFieldSlot, RotateQuest, ActiveQuest
    static retry := Map()
    target := task.Target
    if qs_questInterrupted()
        return false

    switch task.Action {
        case "Collect":
            if task.Quest.Giver = "Honey"
                return false
            field := qs_questField(target)
            if !field
                return false
            QuestGatherField := field
            QuestGatherFieldSlot := task.Slot
            RotateQuest := task.Quest.Giver
            ActiveQuest := task.Quest

        case "Kill":
            nm_OpenMenu()
            nm_Bugrun()

        case "Feed":
            if nowUnix() < retry.Get(target, 0)
                return false
            nm_OpenMenu()
            nm_updateAction("Quest")
            retry[target] := nowUnix() + 300
            return qs_feed(target)
        case "Get":
            if target = "Ant" {
                if HiveBees < 20
                    return false
                nm_OpenMenu()
                QuestAnt := true
                try return nm_Ant()
                finally QuestAnt := false
            }
            color := StrReplace(target, "Boost")
            if !qs_questBoosterReady(color)
                return false
            nm_OpenMenu()
            nm_updateAction("Booster")
            nm_toBooster(color)
        default:
            return false
    }
    return true
}

nm_Quest() {
    global PolarQuestCheck, BlackQuestCheck, BrownQuestCheck, RileyQuestCheck, BuckoQuestCheck, HoneyQuestCheck
    global QuestGatherField, QuestGatherFieldSlot, ActiveQuest, RotateQuest
    static givers := ["Polar", "Black", "Bucko", "Riley", "Brown", "Honey"]

    if qs_questInterrupted()
        return false

    QuestGatherField := "None"
    QuestGatherFieldSlot := ActiveQuest := 0
    RotateQuest := ""
    qs_questMobs()
    queue := Map("Feed", [], "Get", [], "Kill", [], "Collect", [], "Petal", [])
    acted := false
    for giver in givers {
        if !%giver%QuestCheck
            continue
        if qs_questInterrupted()
            return false
        nm_setShiftLock(false)
        quest := qs_questSearch(giver, true, &missing)
        if missing
            quest := qs_questSearch(giver, true, &missing)

        if missing {
            if !qs_questVisit(giver, &quest, &progress)
                continue
            acted := true
        } else if !quest || !(progress := qs_questProgress(quest))
            continue

        qs_questStatus(quest)
        if qs_questInterrupted()
            return false
        if !(progress is Array) {
            if !quest.Complete || !qs_questVisit(giver, &nextQuest, &nextProgress, quest)
                continue
            acted := true
            quest := nextQuest
            progress := nextProgress
            qs_questStatus(quest)
        }

        for task in qs_questObjectives(quest, progress) {
            if task.Action = "Kill" && !qs_questMobs(giver, task.Target)
                continue
            if task.Target = "Any"
                continue
            task.Quest := quest
            priority := task.Action = "Collect" && qs_questPetal(quest, task.Slot) ? "Petal" : task.Action
            queue[priority].Push(task)
        }
    }

    for priority in ["Feed", "Get", "Kill", "Collect", "Petal"] {
        tried := Map()
        for task in queue[priority] {
            if qs_questInterrupted()
                return false
            if tried.Has(task.Target)
                continue
            tried[task.Target] := true
            if !qs_questExecute(task)
                continue
            if task.Action = "Collect"
                return true
            acted := true
            break
        }
    }
    return acted
}

qs_questGatherCheck(refresh := false) {
    global ActiveQuest, QuestGatherFieldSlot
    static max_misses := 3

    if !ActiveQuest
        return false

    giver := ActiveQuest.Giver
    if refresh {
        nm_setShiftLock(false)
        loop max_misses {
            quest := qs_questSearch(giver)
            if quest && RegExReplace(quest.Title, "[^a-zA-Z0-9]") = RegExReplace(ActiveQuest.Title, "[^a-zA-Z0-9]")
                break
            if A_Index = max_misses || qs_questInterrupted()
                return false
        }
        quest.Bars := ActiveQuest.Bars
        ActiveQuest := quest
        ActiveQuest.Misses := 0
    }

    progress := qs_questProgress(ActiveQuest)
    if !progress {
        misses := ActiveQuest.HasOwnProp("Misses") ? ActiveQuest.Misses : 0
        ActiveQuest.Misses := misses + 1
        return ActiveQuest.Misses < max_misses
    }

    ActiveQuest.Misses := 0
    qs_questMobs(giver)
    qs_questStatus(ActiveQuest)
    if !(progress is Array)
        return false

    for task in qs_questObjectives(ActiveQuest, progress) {
        if task.Action = "Kill"
            qs_questMobs(giver, task.Target)
    }

    for slot in progress {
        if slot = QuestGatherFieldSlot
            return true
    }
    return false
}

qs_questVisit(giver, &nextQuest, &nextProgress, completed?) {
    global LastBlackQuest, LastBrownQuest
    static retry := Map(), retry_seconds := 300, bear_cooldown := 3600
    now := nowUnix()

    if qs_questInterrupted() || now < retry.Get(giver, 0)
        return false

    if (giver = "Black" && now - LastBlackQuest < bear_cooldown)
        || (giver = "Brown" && now - LastBrownQuest < bear_cooldown)
        return false

    nm_updateAction("Quest")
    nm_OpenMenu()
    dialogue := qs_gotoQuestgiver(giver)
    retry[giver] := nowUnix() + retry_seconds
    if !dialogue
        return false

    timed := giver = "Black" || giver = "Brown"
    if timed && dialogue = "Finished"
        qs_incrementQuestVisit(giver, completed?)

    nextQuest := qs_questSearch(giver)
    if !nextQuest || !((nextProgress := qs_questProgress(nextQuest)) is Array)
        return false

    if !timed || dialogue != "Finished"
        qs_incrementQuestVisit(giver, completed?)

    retry.Delete(giver)
    nm_setStatus("Starting", nextQuest.Title)

    return true
}

qs_incrementQuestVisit(giver, completed?) {
    global LastBlackQuest, LastBrownQuest

    if giver = "Black" || giver = "Brown" {
        key := "Last" giver "Quest"
        %key% := nowUnix()
        IniWrite %key%, "settings\nm_config.ini", "Quests", key
    }

    if IsSet(completed) && completed.Complete {
        completed.Complete := false
        if giver != "Honey"
            nm_IncrementStat("QuestsComplete")
    }
}

qs_gotoQuestgiver(giver) {
    global HiveConfirmed, QuestGatherField

    QuestGatherField := "None"
    path := paths["gtq"][giver]
    nm_setShiftLock(false)

    loop 2 {
        nm_Reset()
        HiveConfirmed := 0
        nm_setStatus("Traveling", "Questgiver: " giver)

        nm_createPath(path)
        KeyWait "F14", "D T5 L"
        KeyWait "F14", "T120 L"
        nm_endWalk()

        dialogue := false
        loop 2 {
            Sleep 500
            if nm_imgSearch("e_button.png", 30, "high")[1] != 0
                continue

            if !dialogue
                dialogue := "Attempted"

            SendInput "{" SC_E " down}"
            Sleep 100
            SendInput "{" SC_E " up}"
            Sleep 2000

            hwnd := GetRobloxHWND()
            offsetY := GetYOffset(hwnd)

            loop 500 {
                GetRobloxClientPos(hwnd)
                x := windowX + windowWidth // 2
                y := windowY + 2 * windowHeight // 3

                screen := Gdip_BitmapFromScreen((x - 50) "|" y "|100|" windowHeight // 3)
                found := Gdip_ImageSearch(screen, bitmaps["dialog"], &pos, , , , , 10, , 3)
                Gdip_DisposeImage(screen)

                if found != 1 {
                    if found = 0 && A_Index > 1
                        dialogue := "Finished"
                    break
                }

                MouseMove x, y + StrSplit(pos, ",")[2] - 15
                Click
                Sleep 150
            }

            MouseMove windowX + 350, windowY + offsetY + 100
        }

        if dialogue
            return dialogue
    }
    return false
}

qs_feed(food) {
    global windowX, windowY, windowWidth, windowHeight
    static step := "50", FeedAttempts := 10, hoverMs := 350

    nm_setShiftLock(false)
    nm_Reset(0, 0, 0, 1)
    nm_setStatus("Feeding", food)

    pos := nm_InventorySearch(food)
    if !pos {
        nm_setStatus("Missing", food)
        nm_OpenMenu()
        return false
    }

    hwnd := GetRobloxHWND()
    fed := false
    
    loop FeedAttempts {
        if !hwnd || !WinActive("ahk_id " hwnd) || !GetRobloxClientPos(hwnd)
            break

        x := windowX + windowWidth // 2
        y := windowY + 41 * windowHeight // 100 - 10 * (A_Index - 1)
        MouseClickDrag "Left", windowX + pos[1], windowY + pos[2], x, y, 5
        Sleep 500

        if !qs_feedPrompt(&feedX, &feedY, &inputX)
            continue

        MouseMove inputX, feedY
        Sleep hoverMs
        MouseGetPos &mx, &my

        if Abs(mx - inputX) > 3 || Abs(my - feedY) > 3
            break

        Click
        Sleep 200
        loop parse step {
            SendEvent "{Text}" A_LoopField
            Sleep 200
        }

        loop 5 {
            Sleep 200
            if qs_feedPrompt(&feedX, &feedY, , &amount) && amount != ""
                break
        }
        if amount = ""
            break

        MouseMove feedX, feedY
        Sleep hoverMs
        MouseGetPos &mx, &my
        if !WinActive("ahk_id " hwnd) || Abs(mx - feedX) > 3 || Abs(my - feedY) > 3
            break

        Click
        Sleep 250
        MouseMove windowX + 350, windowY + GetYOffset(hwnd) + 100

        clear := 0
        loop 30 {
            Sleep 100
            if !WinActive("ahk_id " hwnd)
                break
            clear := qs_feedPrompt(, , , , &readOK) || !readOK ? 0 : clear + 1
            if clear = 2 {
                fed := true
                break
            }
        }
        break
    }

    nm_OpenMenu()
    nm_setStatus(fed ? "Completed" : "Failed", "Feed " food)
    return fed
}

qs_feedPrompt(&feedX?, &feedY?, &inputX?, &amount?, &readOK?) {
    global OCREngine, windowX, windowY, windowWidth, windowHeight

    readOK := false
    amount := ""

    x := windowX + (windowWidth - 500) // 2
    y := windowY + windowHeight // 2 - 75
    
    pBM := Gdip_BitmapFromScreen(x "|" y "|500|200")
    if pBM <= 1
        return false

    try words := OCREngine.ReadFromGpBitmap(pBM).Words
    catch
        return false
    finally
        Gdip_DisposeImage(pBM)
    
    readOK := true
    
    for word in words {
        if !RegExMatch(word.Text, "i)\bfeed\b")
            continue

        feedX := x + Round(word.X + word.Width / 2)
        feedY := y + Round(word.Y + word.Height / 2)

        inputX := feedX + 140
        for number in words {
            if !RegExMatch(number.Text, "^\d+$")
                continue

            nx := x + Round(number.X + number.Width / 2)
            ny := y + Round(number.Y + number.Height / 2)

            if Abs(nx - inputX) > 50 || Abs(ny - feedY) > word.Height
                continue

            inputX := nx
            amount := number.Text
            
            break
        }
        return true
    }
    return false
}
