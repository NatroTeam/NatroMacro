/************************************************************************
 * @description Digit Detection used to read multipliers
 * @author ninju
 * @version 0.0.0
 ***********************************************************************/
Class DigitDetection {
    static dll := ""
    static init(dll := A_ScriptDir "\lib\digit_detection" . A_PtrSize * 8 . ".dll") {
        this.dll := dll
        if !DllCall("LoadLibrary", "str", this.dll, "ptr")
            throw Error("Could not load " this.dll)
        v := this.version()
        if (v != 0)
            throw Error("Wrong digit_detection DLL version (" v ", need 0.0.0)")
    }
    /**
     * Returns (VERSION_MAJOR << 16) | (VERSION_MINOR << 8) | VERSION_PATCH
     * @returns {Integer} 
     */
    static version() {
        return DllCall(this.dll "\version", "Cdecl Int")
    }
    static get_template_width(ch) => DllCall(this.dll "\get_template_width", "Int", ch, "Cdecl Int")
    static get_template_height(ch) => DllCall(this.dll "\get_template_height", "Int", Ord(ch), "Cdecl Int")
    static get_template_dimensions(ch, &width, &height) => DllCall(this.dll "\get_template_dimensions", "Int", Ord(ch), "Int*", &width:=0, "Int*", &height:=0, "Cdecl Int")
    static read_char(scan0, stride, width, height, x, y, maxShift, &outScore, &outX, &outY) => DllCall(this.dll "\read_char", "Ptr", scan0, "Int", stride, "Int", width, "Int", height
        , "Int", x, "Int", y, "Int", maxShift
        , "Int*", &outScore:=0, "Int*", &outX:=0, "Int*", &outY:=0, "Cdecl Int")
    static find_char(ch, scan0, stride, width, height, region_x, region_y, region_width, region_height, &outX, &outY) => DllCall(this.dll "\find_char", "Int", Ord(ch), "Ptr", scan0, "Int", stride, "Int", width, "Int", height
        , "Int", region_x, "Int", region_y, "Int", region_width, "Int", region_height
        , "Int*", &outX:=0, "Int*", &outY:=0, "Cdecl Int")

    static ReadMultiplier(pBitmap, sx, sy, sw, sh, minScore := 850) {
        Gdip_LockBits(pBitmap, sx, sy, sw, sh, &stride:=0, &scan0:=0, &bd:=0, 1)
        result := this._Read(scan0, stride, sw, sh, minScore)
        Gdip_UnlockBits(pBitmap, &bd)
        return result
    }
    static _Read(scan0, stride, w, h, minScore) {
        static x_template_width := this.get_template_width(Ord("x"))
        s := this.find_char("x", scan0, stride, w, h, 0, 0, w, h, &ax := 0, &ay := 0)
        if (s < minScore || s == -1) ; to debug region a throw can be inserted by checking if (s == -1)
            return 1

        digits := ""
        nx := ax + x_template_width - 2
        ny := ay - 3
        loop 3 {
            ch := this.read_char(scan0, stride, w, h, nx, ny, 3
                , &score := 0, &ox := 0, &oy := 0)
            if (ch = "")
                break
            if (score < minScore)
                break
            digits .= Chr(ch)
            nx := ox + this.get_template_width(ch)
            ny := oy - 3
        }
        return digits
    }
    
}
