/************************************************************************
 * @description UWP OCR class.
 * @author Myurius
 * @date 2026/12/06
 **********************************************************************
 */
class OCR {
    static VTable => {
        QueryInterface: 0,
        AddRef: 1,
        Release: 2,
        GetIids: 3,
        GetRuntimeClassName: 4,
        GetTrustLevel: 5,
        get_MaxImageDimension: 6,
        get_AvailableRecognizerLanguages: 7,
        IsLanguageSupported: 8,
        TryCreateFromLanguage: 9,
        TryCreateFromUserProfileLanguages: 10
    }

    static Init() {
        className := "Windows.Media.Ocr.OcrEngine"
        IIDIOcrEngineStatics := "{5BFFA85A-3384-3540-9940-699120D428A8}"
        engineFactory := OCR.ActivationFactory(className, IIDIOcrEngineStatics)
        OCR.DefineProp("Factory", {Get: (*) => engineFactory})

        className := "Windows.Graphics.Imaging.SoftwareBitmap"
        IIDISoftwareBitmapStatics := "{DF0385DB-672F-4A9D-806E-C2442F343E86}"
        bitmapFactory := OCR.ActivationFactory(className, IIDISoftwareBitmapStatics)
        OCR.SoftwareBitmap.DefineProp("Factory", {Get: (*) => bitmapFactory})
        
        className := "Windows.Storage.Streams.Buffer"
        IIDIBufferFactory := "{71AF914D-C10F-484B-BC50-14BC623B3A27}"
        bufferFactory := OCR.ActivationFactory(className, IIDIBufferFactory)
        OCR.IBuffer.DefineProp("Factory", {Get: (*) => bufferFactory})
        
        className := "Windows.Globalization.Language"
        IIDILanguageFactory := "{9B0252AC-0C27-44F8-B792-9793FB66C63E}"
        languageFactory := OCR.ActivationFactory(className, IIDILanguageFactory)
        OCR.ILanguage.DefineProp("Factory", {Get: (*) => languageFactory})
    }
    static Call(languageTag?) {
        if !OCR.HasOwnProp("Factory")
            throw Error("OCR.Init needs to be invoked before OCR.Call", -1)

        if IsSet(languageTag) {
            ILanguage := OCR.ILanguage.FromLanguageTag(languageTag)
            ComCall(OCR.VTable.TryCreateFromLanguage, OCR.Factory.Ptr, "ptr", ILanguage.Ptr, "ptr*", &engine := 0)
        } else {
            ComCall(OCR.VTable.TryCreateFromUserProfileLanguages, OCR.Factory.Ptr, "ptr*", &engine := 0)
        }

        if engine = 0
            throw Error("Could not resolve OCR language", -1)

        return {Ptr: engine, Base: OCR.Engine.Prototype}
    }

    class Engine {
        static VTable => {
            QueryInterface: 0,
            AddRef: 1,
            Release: 2,
            GetIids: 3,
            GetRuntimeClassName: 4,
            GetTrustLevel: 5,
            RecognizeAsync: 6,
            get_RecognizerLanguage: 7
        }

        /**
         * Returns an OCR.OcrResult object containing the OCR result. Throws an error on fail.
         * @param pBitmap The bitmap to invoke OCR on.
         * @param {Integer} pollInterval The sleep duration between each status poll.
         * @returns {OCR.OcrResult} 
         */
        ReadFromGpBitmap(pBitmap, pollInterval := 10, returnText := false) {
            static IIDIAsyncInfo := "{00000036-0000-0000-C000-000000000046}"
            static Close := 10, get_Status := 7, get_ErrorCode := 8

            SoftwareBitmap := OCR.SoftwareBitmap(pBitmap)
            ComCall(OCR.Engine.VTable.RecognizeAsync, this.Ptr,
                "ptr", SoftwareBitmap.Ptr,
                "ptr*", &ptr := 0
            )
            IAsyncOperation := OCR.IAsyncOperation(ptr)
            IAsyncInfo := ComObjQuery(IAsyncOperation.Ptr, IIDIAsyncInfo)
            loop {
                ComCall(get_Status, IAsyncInfo.Ptr, "int*", &status := 0)
                if status != OCR.IAsyncOperation.AsyncStatus.Started
                    break
                Sleep(-1)
                (pollInterval > 0 && Sleep(pollInterval))
            }

            switch status {
                case OCR.IAsyncOperation.AsyncStatus.Completed:
                    try result := IAsyncOperation.GetResult(returnText)
                    catch as e
                        result := e
                case OCR.IAsyncOperation.AsyncStatus.Canceled:
                    result := Error("OCR operation was canceled")
                case OCR.IAsyncOperation.AsyncStatus.Error:
                ComCall(get_ErrorCode, IAsyncInfo.Ptr, "uint*", &errorCode := 0)
                result := Error("Async operation error: " ErrorNameFromCode(errorCode))
            }

            ComCall(Close, IAsyncInfo)
            if result is Error {
                throw result
            } else {
                return result
            }

            ErrorNameFromCode(errorCode) {
                static errors := Map(
                    0x80004005, "E_FAIL",
                    0x8007000E, "E_OUTOFMEMORY",
                    0x80070057, "E_INVALIDARG",
                    0x80070005, "E_ACCESSDENIED",
                    0x80004002, "E_NOINTERFACE",
                    0x80040154, "REGDB_E_CLASSNOTREG",
                    0x80010106, "RPC_E_CHANGED_MODE",
                    0x800704C7, "ERROR_CANCELLED",
                    0x80070006, "E_HANDLE",
                    0x8007000D, "ERROR_INVALID_DATA",
                    0x800700AA, "ERROR_BUSY"
                )
                return errors.Get(errorCode, "Unknown error code (" errorCode ")")
            }
        }
        __Delete() => ObjRelease(this.Ptr)
    }

    class OcrResult {
        static VTable => {
            QueryInterface: 0,
            AddRef: 1,
            Release: 2,
            GetIids: 3,
            GetRuntimeClassName: 4,
            GetTrustLevel: 5,
            get_Lines: 6,
            get_TextAngle: 7,
            get_Text: 8
        }

        __New(IOcrResult) {
            ComCall(OCR.OcrResult.VTable.get_Text, IOcrResult, "ptr*", &ptr := 0)
            text := OCR.HSTRING.FromPtr(ptr).ToString()

            lines := [], words := []
            ComCall(OCR.OcrResult.VTable.get_Lines, IOcrResult, "ptr*", &ptr := 0)
            IVectorView := OCR.IVectorView(ptr)
            lineCount := IVectorView.Length
            loop lineCount {
                index := A_Index - 1
                IOcrLine := IVectorView[index]
                line := OCR.OcrResult.Line(IOcrLine)
                lines.Push(line)
                words.Push(line.Words*)
            }

            this.Lines := lines
            this.Words := words
            this.Text := text
            this.Ptr := IOcrResult
        }
        __Delete() => ObjRelease(this.Ptr)

        class Line {
            __New(IOcrLine) {
                static getWords := 6, get_Text := 7 

                ComCall(get_Text, IOcrLine, "ptr*", &ptr := 0)
                text := OCR.HSTRING.ConvertAndDelete(ptr)

                words := []
                ComCall(getWords, IOcrLine, "ptr*", &ptr := 0)
                IVectorView := OCR.IVectorView(ptr)
                wordCount := IVectorView.Length
                loop wordCount {
                    index := A_Index - 1
                    IOcrWord := IVectorView[index]
                    word := OCR.OcrResult.Word(IOcrWord)
                    words.Push(word)

                    if index = 0 {
                        lineX := word.X, lineY := word.Y
                        lineRight := word.X + word.Width
                        lineBottom := word.Y + word.Height
                    }
                    lineX := Min(lineX, word.X), lineY := Min(lineY, word.Y)
                    lineRight := Max(lineRight, word.X + word.Width)
                    lineBottom := Max(lineBottom, word.Y + word.Height)
                }

                this.X := lineX, this.Y := lineY
                this.Width := lineRight - lineX
                this.Height := lineBottom - lineY
                this.Words := words, this.Text := text
                this.Ptr := IOcrLine
            }
            __Delete() => ObjRelease(this.Ptr)
        }

        class Word {
            __New(IOcrWord) {
                static get_BoundingRect := 6, get_Text := 7 

                ComCall(get_Text, IOcrWord, "ptr*", &ptr := 0)
                text := OCR.HSTRING.ConvertAndDelete(ptr)

                rect := Buffer(16)
                ComCall(get_BoundingRect, IOcrWord, "ptr", rect.Ptr)
                x := NumGet(rect.Ptr, "float")
                y := NumGet(rect.Ptr, 4, "float")
                width := NumGet(rect.Ptr, 8, "float")
                height := NumGet(rect.Ptr, 12, "float")

                this.X := x
                this.Y := y
                this.Width := width
                this.Height := height
                this.Text := text
                this.Ptr := IOcrWord
            }
            __Delete() => ObjRelease(this.Ptr)
        }
    }

    class SoftwareBitmap {
        __New(pBitmap) {
            static CreateCopyWithAlphaFromBuffer := 10, BitmapPixelFormatBgra8 := 87, BitmapAlphaModeStraight := 1
            static ImageLockModeRead := 1, PixelFormat32bppARGB := 0x26200A, Ok := 0

            if !IsInteger(pBitmap) || pBitmap <= 1
                throw ValueError("OCR requires a GDI+ bitmap pointer", -1)

            DllCall("GdiPlus\GdipGetImageWidth", "ptr", pBitmap, "uint*", &width := 0, "int")
            DllCall("GdiPlus\GdipGetImageHeight", "ptr", pBitmap, "uint*", &height := 0, "int")

            rect := Buffer(16)
            NumPut("int", 0, "int", 0, "int", width, "int", height, rect.Ptr)
            BitmapData := Buffer(16 + (2 * A_PtrSize))
            status := DllCall("Gdiplus\GdipBitmapLockBits",
                "ptr", pBitmap,
                "ptr", rect.Ptr,
                "int", ImageLockModeRead,
                "int", PixelFormat32bppARGB,
                "ptr", BitmapData.Ptr,
                "int"
            )
            if status != Ok
                throw Error("Gdiplus status error: " status, -1)

            try {
                rowSize := 4 * width
                bitmapSize := width * 4 * height
                IBuffer := OCR.IBuffer(bitmapSize)
                destination := IBuffer.GetBufferPtr()
                stride := NumGet(BitmapData, 8, "int")
                scan0 := NumGet(BitmapData, 16, "ptr")
                ptr := scan0

                if rowSize = stride {
                    DllCall("ntdll\RtlMoveMemory",
                        "ptr", destination,
                        "ptr", ptr,
                        "ptr", bitmapSize
                    )
                } else {
                    loop height {
                        DllCall("ntdll\RtlMoveMemory",
                            "ptr", destination,
                            "ptr", ptr,
                            "ptr", rowSize
                        )
                        ptr += stride
                        destination += rowSize
                    }
                }
                IBuffer.PutLength(bitmapSize)
                ComCall(CreateCopyWithAlphaFromBuffer, OCR.SoftwareBitmap.Factory.Ptr, 
                    "ptr", IBuffer.Ptr,
                    "int", BitmapPixelFormatBgra8,
                    "int", width,
                    "int", height,
                    "int", BitmapAlphaModeStraight,
                    "ptr*", &bitmap := 0
                )
                this.Ptr := bitmap
            } catch as e {
                throw e
            } finally {
                DllCall("GdiPlus\GdipBitmapUnlockBits",
                    "ptr", pBitmap,
                    "ptr", BitmapData.Ptr,
                    "int"
                )
            }
        }
        __Delete() => ObjRelease(this.Ptr)
    }

    class IBuffer {
        static VTable => {
            QueryInterface: 0,
            AddRef: 1,
            Release: 2,
            GetIids: 3,
            GetRuntimeClassName: 4,
            GetTrustLevel: 5,
            get_Capacity: 6,
            get_Length: 7,
            put_Length: 8
        }
        
        __New(capacity) {
            static Create := 6
            ComCall(Create, OCR.IBuffer.Factory.Ptr, "uint", capacity, "ptr*", &ptr := 0)
            this.Ptr := ptr
        }
        __Delete() => ObjRelease(this.Ptr)
        GetBufferPtr() {
            static IIDIBufferByteAccess := "{905A0FEF-BC53-11DF-8C49-001E4FC686DA}", Buffer := 3
            IBufferBytesAccess := ComObjQuery(this.Ptr, IIDIBufferByteAccess)
            ComCall(Buffer, IBufferBytesAccess.Ptr, "ptr*", &buf := 0)
            return buf
        }
        PutLength(size) => ComCall(OCR.IBuffer.VTable.put_Length, this.Ptr, "uint", size)
    }

    class IAsyncOperation {
        static VTable => {
            QueryInterface: 0,
            AddRef: 1,
            Release: 2,
            GetIids: 3,
            GetRuntimeClassName: 4,
            GetTrustLevel: 5,
            put_Completed: 6,
            get_Completed: 7,
            GetResults: 8
        }
        static AsyncStatus => {
            Started: 0,
            Completed: 1,
            Canceled: 2,
            Error: 3
        }

        __New(ptr) => this.Ptr := ptr
        __Delete() => ObjRelease(this.Ptr)
        GetResult(returnText := false) {
            ComCall(OCR.IAsyncOperation.VTable.GetResults, this.Ptr, "ptr*", &IOcrResult := 0)
            if returnText {
                ComCall(OCR.OcrResult.VTable.get_Text, IOcrResult, "ptr*", &ptr := 0)
                ObjRelease(IOcrResult)
                return OCR.HSTRING.FromPtr(ptr).ToString()
            } else {
                return OCR.OcrResult(IOcrResult)
            }
        }
    }

    class IVectorView {
        static VTable => {
            QueryInterface: 0,
            AddRef: 1,
            Release: 2,
            GetIids: 3,
            GetRuntimeClassName: 4,
            GetTrustLevel: 5,
            GetAt: 6,
            get_Size: 7,
            IndexOf: 8,
            GetMany: 9
        }

        __New(ptr) => this.Ptr := ptr 
        __Delete() => ObjRelease(this.Ptr)
        __Item[index] {
            Get {
                ComCall(OCR.IVectorView.VTable.GetAt, this.Ptr, "uint", index, "ptr*", &item := 0)
                return item
            }
        }
        Length {
            Get {
                ComCall(OCR.IVectorView.VTable.get_Size, this.Ptr, "uint*", &size := 0)
                return size
            }
        }
    }

    class ILanguage {
        static VTable => {
            QueryInterface: 0,
            AddRef: 1,
            Release: 2,
            GetIids: 3,
            GetRuntimeClassName: 4,
            GetTrustLevel: 5,
            get_LanguageTag: 6,
            get_DisplayName: 7,
            get_NativeName: 8,
            get_Script: 9
        }

        static FromPtr(ptr) => {Ptr: ptr, Base: OCR.ILanguage.Prototype}
        static FromLanguageTag(tag) {
            static CreateLanguage := 6
            HSTRING := OCR.HSTRING(tag)
            ComCall(CreateLanguage, OCR.ILanguage.Factory.Ptr,
                "ptr", HSTRING.Ptr,
                "ptr*", &language := 0
            )
            return {Ptr: language, Base: OCR.ILanguage.Prototype}
        }

        TagLanguage {
            Get {
                ComCall(OCR.ILanguage.VTable.get_LanguageTag, this.Ptr, "ptr*", &ptr := 0)
                return OCR.HSTRING.ConvertAndDelete(ptr)
            }
        }
        __Delete() => ObjRelease(this.Ptr)
    }

    class IID {
        static Call(interface) {
            IID := Buffer(16)
            DllCall("ole32\CLSIDFromString",
                "wstr", interface,
                "ptr", IID.Ptr,
                "hresult")
            return IID
        }
    }

    class HSTRING {
        static FromPtr(ptr) => {Ptr: ptr, Base: OCR.HSTRING.Prototype}
        static ConvertAndDelete(ptr) => OCR.HSTRING.FromPtr(ptr).ToString()

        __New(str) {
            DllCall("combase\WindowsCreateString",
                "wstr", str,
                "uint", StrLen(str),
                "ptr*", &ptr := 0,
                "hresult")
            this.Ptr := ptr 
        }
        __Delete() => DllCall("combase\WindowsDeleteString", "ptr", this.Ptr, "hresult")
        ToString(ret := "wstr") => DllCall("combase\WindowsGetStringRawBuffer", "ptr", this.Ptr, "uint*", 0, ret)
    }

    class ActivationFactory {
        __New(className, IID) {
            DllCall("combase\RoGetActivationFactory",
                "ptr", OCR.HSTRING(className).Ptr,
                "ptr", OCR.IID(IID).Ptr,
                "ptr*", &factory := 0,
                "hresult")
            this.Ptr := factory
        }
        __Delete() => ObjRelease(this.Ptr)
    } 
}
