BloomVision() {
    global windowX, windowY, windowWidth, windowHeight
    static ga_root := 2, frame_gap_ms := 30, required_hits := 2
    static tracker_x := 0, tracker_y := 4, tracker_hits := 8

    hwnd := GetRobloxHWND()
    if !hwnd || !GetRobloxClientPos(hwnd)
        return false

    root := DllCall("GetAncestor", "Ptr", hwnd, "UInt", ga_root, "Ptr")
    width := windowWidth, height := windowHeight
    if !root || !WinActive("ahk_id " root) || width <= 0 || height <= 0
        return false

    static dll := A_ScriptDir "\lib\BloomVision\BloomVision" (A_PtrSize * 8) ".dll"
    static module := DllCall("LoadLibrary", "Str", dll, "Ptr")
    if !module
        throw Error("Cannot load " dll)

    static bloomProc := DllCall("GetProcAddress", "Ptr", module, "AStr", "bloom", "Ptr")
    static state_size := DllCall(dll "\bloom_size", "Cdecl UPtr")
    if !bloomProc || state_size < tracker_hits + 4
        throw Error("Incompatible BloomVision DLL")

    state := Buffer(state_size, 0)
    screen := GetDC()
    if !screen
        return false

    memory := bitmap := previous := 0
    try {
        memory := CreateCompatibleDC(screen)
        bitmap := CreateDIBSection(width, -height, screen, 32, &pixels := 0)
        if !memory || !bitmap || !pixels
            return false

        previous := SelectObject(memory, bitmap)
        if !previous || previous = -1
            return false

        loop required_hits {
            if !WinActive("ahk_id " root) || !GetRobloxClientPos(hwnd)
                return false
            if windowWidth != width || windowHeight != height
                return false

            if !BitBlt(memory, 0, 0, width, height, screen, windowX, windowY)
                return false
            DllCall("gdi32\GdiFlush")

            direction := DllCall(bloomProc, "Ptr", state, "Ptr", pixels, "Int", width,
                "Int", height, "UInt", A_TickCount, "Cdecl Int")
            if direction < 0 || NumGet(state, tracker_hits, "UInt") < A_Index
                return false
            if A_Index < required_hits
                Sleep frame_gap_ms
        }

        return {DX: NumGet(state, tracker_x, "Int"), DY: NumGet(state, tracker_y, "Int"), Direction: direction}
    } finally {
        if previous && previous != -1
            SelectObject(memory, previous)
        if bitmap
            DeleteObject(bitmap)
        if memory
            DeleteDC(memory)
        ReleaseDC(screen)
    }
}
