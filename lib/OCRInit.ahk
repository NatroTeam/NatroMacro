#Include "OCR.ahk"

OCRInit(&windowsVersion?, &languageTag?) {
    static nonLatin := "i)^(ar|bg|el|ja|ko|ru|zh|sr-Cyrl)\b"
    windowsVersion := "Cannot detect Windows version"
    for SWbemObject in ComObjGet("winmgmts:").ExecQuery("SELECT * FROM Win32_OperatingSystem") {
        version := SWbemObject.Version
        windowsVersion := SubStr(version, 1, InStr(version, ".") - 1)
    }

    if windowsVersion == "Cannot detect Windows version" || windowsVersion < 10 {
        MsgBox(
            (
            "
            Detected Windows version not supported: " windowsVersion ".

            Natro requires Windows 10 or later because its OCR functionality relies on the Windows OCR API, which is
            unavailable on older Windows versions.
            "
            ), 
            "Error", "Icon!"
        )
        return false
    }

    OCR.Init()
    ComCall(OCR.VTable.get_AvailableRecognizerLanguages, OCR.Factory.Ptr, "ptr*", &ptr := 0)
    IVectorView := OCR.IVectorView(ptr)
    loop IVectorView.Length {
        index := A_Index - 1
        ptr := IVectorView[index]
        ILanguage := OCR.ILanguage.FromPtr(ptr)
        tag := ILanguage.TagLanguage
        if !IsSet(languageTag) || !(tag ~= nonLatin) || languageTag ~= nonLatin
            languageTag := tag
        if InStr(tag, "en-") = 1
            break
    }

    if !IsSet(languageTag) {
        MsgBox(
            (
            "
            Natro requires at least one installed Windows OCR language pack to function, but none could be found on your system.

            To resolve this, install an OCR language pack through Windows Settings:
                1. Open Settings → Time & language → Language & region.
                2. Select Add a language.
                3. Choose your preferred language pack and install it.
                    English or other latin language are required to reduce
                    mistakes as OCR can be inconsistent.
            "
            ),
            "Error", "Icon!"
        )
        return false
    }

    if languageTag ~= nonLatin {
        MsgBox(
            (
            "
            You have installed the following lanaguage pack: " languageTag ".

            A Latin-alphabet language pack is recommended for OCR.
            The macro will still work, although certain tasks may not work as intended. To resolve this, install an OCR language pack
            through Windows Settings:
            1. Open Settings → Time & language → Language & region.
            2. Select Add a language.
            3. Choose your preferred language pack and install it.
                English or other latin language are required to reduce
                mistakes as OCR can be inconsistent.
            "
            ),
            "Warning", "Icon! T60"
        )
    }

    return OCR(languageTag)
}
