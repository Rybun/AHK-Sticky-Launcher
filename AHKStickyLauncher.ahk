#Requires AutoHotkey v2.0
#SingleInstance Force

; ============================================================
;  AHK STICKY LAUNCHER
;
;  Estructura de carpetas en %USERPROFILE%\AHK Sticky Launcher\:
;
;    <NombreGrupo>\
;      Al lanzar esto\
;        trigger.txt   <- Patrones de proceso, uno por linea (admite * y ?)
;                         Tambien puede ser un acceso directo (.lnk)
;      Lanza esto\
;        App1.lnk      <- Accesos directos de las apps a abrir/cerrar
;        App2.lnk
;
;  Comportamiento:
;    - Cada segundo comprueba si algun proceso activo encaja con los patrones.
;    - Si encaja y el grupo no estaba activo: lanza las apps de "Lanza esto"
;      (solo las que no estuvieran ya abiertas antes).
;    - Si deja de encajar y el grupo estaba activo: cierra solo las apps
;      que el script abrio (no toca las que ya estaban abiertas).
; ============================================================

; ---- Bandeja del sistema ----
A_IconTip := "AHK Sticky Launcher"
A_TrayMenu.Delete()
A_TrayMenu.Add("AHK Sticky Launcher", (*) => 0)
A_TrayMenu.Disable("AHK Sticky Launcher")
A_TrayMenu.Add()
A_TrayMenu.Add("Recargar", (*) => Reload())
A_TrayMenu.Add("Salir",    (*) => ExitApp())

; ---- Globals ----
gBasePath := EnvGet("USERPROFILE") . "\AHK Sticky Launcher"
gGroups   := []

; ============================================================
;  ARRANQUE
; ============================================================

if !DirExist(gBasePath) {
    resp := MsgBox(
        "No se encontro la carpeta base:`n" . gBasePath
            . "`n`nDeseas crearla con un ejemplo de configuracion?",
        "AHK Sticky Launcher", "YesNo Icon?"
    )
    if resp = "Yes" {
        CrearCarpetasEjemplo()
        MsgBox(
            "Carpetas de ejemplo creadas en:`n" . gBasePath
                . "`n`nConfigura tus grupos y vuelve a iniciar el script.",
            "AHK Sticky Launcher", "OK Iconi"
        )
    }
    ExitApp
}

gGroups := CargarGrupos()

if gGroups.Length = 0 {
    MsgBox(
        "No se encontraron grupos validos en:`n" . gBasePath
            . "`n`nCada subcarpeta debe contener 'Al lanzar esto' y 'Lanza esto'."
            . "`n`n- 'Al lanzar esto': al menos un .txt con patrones o un .lnk"
            . "`n- 'Lanza esto': al menos un acceso directo (.lnk)",
        "AHK Sticky Launcher", "OK Icon!"
    )
    ExitApp
}

SetTimer(MonitorearProcesos, 1000)
return

; ============================================================
;  TEMPORIZADOR -- se ejecuta cada segundo
; ============================================================

MonitorearProcesos() {
    global gGroups
    for grupo in gGroups {
        activo := AlgunTriggerActivo(grupo.triggers)
        if activo && !grupo.isActive {
            grupo.isActive := true
            LanzarApps(grupo)
        } else if !activo && grupo.isActive {
            grupo.isActive := false
            CerrarApps(grupo)
        }
    }
}

; ============================================================
;  DETECCION DE PROCESOS
; ============================================================

AlgunTriggerActivo(triggers) {
    for patron in triggers {
        if ProcesoExisteConPatron(patron)
            return true
    }
    return false
}

ProcesoExisteConPatron(patron) {
    regex := PatronARegex(patron)

    ; 1) Revisar procesos de todas las ventanas existentes
    for hwnd in WinGetList() {
        try {
            if RegExMatch(WinGetProcessName(hwnd), regex)
                return true
        }
    }

    ; 2) Fallback WMI para procesos sin ventana visible
    try {
        wmiPatron := StrReplace(StrReplace(patron, "*", "%"), "?", "_")
        svc := ComObject("WbemScripting.SWbemLocator").ConnectServer()
        for proc in svc.ExecQuery("SELECT Name FROM Win32_Process WHERE Name LIKE '" . wmiPatron . "'")
            return true
    }

    return false
}

; Convierte un patron con wildcards (* ?) a expresion regular PCRE
PatronARegex(patron) {
    specialChars := "\.+^${}()|[]"
    rx := ""
    loop parse, patron {
        ch := A_LoopField
        if ch = "*"
            rx .= ".*"
        else if ch = "?"
            rx .= "."
        else if InStr(specialChars, ch, true)
            rx .= "\" . ch
        else
            rx .= ch
    }
    return "i)^" . rx . "$"
}

; ============================================================
;  CICLO DE VIDA DE LAS APPS
; ============================================================

LanzarApps(grupo) {
    grupo.launched := Map()   ; exeNombre -> true si lo abrimos nosotros
    for appPath in grupo.launchPaths {
        exeNombre := ExeDeRuta(appPath)
        if !exeNombre
            continue
        if WinExist("ahk_exe " . exeNombre) {
            ; Ya estaba abierta: no la abrimos, no la cerraremos
            grupo.launched[exeNombre] := false
        } else {
            try {
                Run(appPath)
                grupo.launched[exeNombre] := true   ; La abrimos nosotros
            }
        }
    }
}

CerrarApps(grupo) {
    for exeNombre, nosotrosLaAbrimos in grupo.launched {
        if !nosotrosLaAbrimos
            continue
        ; Intento de cierre elegante con timeout
        intentos := 0
        while WinExist("ahk_exe " . exeNombre) && intentos < 10 {
            WinClose("ahk_exe " . exeNombre)
            Sleep(300)
            intentos++
        }
        ; Forzar cierre si sigue vivo
        if WinExist("ahk_exe " . exeNombre)
            WinKill("ahk_exe " . exeNombre)
    }
    grupo.launched := Map()
}

; ============================================================
;  CARGA DE CONFIGURACION (solo al arranque)
; ============================================================

CargarGrupos() {
    global gBasePath
    grupos := []

    loop files, gBasePath . "\*", "D" {
        carpetaGrupo := A_LoopFilePath
        nombreGrupo  := A_LoopFileName
        dirTrigger   := carpetaGrupo . "\Al lanzar esto"
        dirLanzar    := carpetaGrupo . "\Lanza esto"

        if !DirExist(dirTrigger) || !DirExist(dirLanzar)
            continue

        ; --- Patrones de disparo ---
        triggers := []
        loop files, dirTrigger . "\*.*" {
            rutaFich := A_LoopFilePath
            ext      := A_LoopFileExt

            if ext = "txt" {
                loop read, rutaFich {
                    linea := Trim(A_LoopReadLine)
                    if linea && !RegExMatch(linea, "^\s*;")
                        triggers.Push(linea)
                }
            } else if ext = "lnk" {
                exe := ExeDeLnk(rutaFich)
                if exe
                    triggers.Push(exe)
            }
        }

        ; --- Accesos directos a lanzar ---
        launchPaths := []
        loop files, dirLanzar . "\*.lnk" {
            launchPaths.Push(A_LoopFilePath)
        }

        if triggers.Length && launchPaths.Length {
            grupos.Push({
                name:        nombreGrupo,
                triggers:    triggers,
                launchPaths: launchPaths,
                isActive:    false,
                launched:    Map()
            })
        }
    }

    return grupos
}

; ============================================================
;  UTILIDADES
; ============================================================

; Devuelve el nombre del .exe dado cualquier tipo de ruta
ExeDeRuta(ruta) {
    SplitPath(ruta, &nombre, , &ext)
    return (ext = "lnk") ? ExeDeLnk(ruta) : nombre
}

; Resuelve el ejecutable destino de un acceso directo .lnk
ExeDeLnk(rutaLnk) {
    try {
        sc := ComObject("WScript.Shell").CreateShortcut(rutaLnk)
        SplitPath(sc.TargetPath, &exeNombre)
        return exeNombre
    } catch {
        return ""
    }
}

; Crea estructura de ejemplo para que el usuario sepa como configurar
CrearCarpetasEjemplo() {
    global gBasePath
    dirTrigger := gBasePath . "\MyWhoosh\Al lanzar esto"
    dirLanzar  := gBasePath . "\MyWhoosh\Lanza esto"

    DirCreate(dirTrigger)
    DirCreate(dirLanzar)

    triggerContent := "; AHK Sticky Launcher - fichero de patrones de proceso`n"
    triggerContent .= "; Un patron por linea. Admite wildcards: * y ?`n"
    triggerContent .= "; Las lineas que empiezan por punto y coma son ignoradas`n"
    triggerContent .= ";`n"
    triggerContent .= "; Ejemplos:`n"
    triggerContent .= ";   MyWhoosh.exe        <- nombre exacto del proceso`n"
    triggerContent .= ";   *Whoosh*            <- cualquier cosa que contenga 'Whoosh'`n"
    triggerContent .= ";   my_app_?.exe        <- ? sustituye exactamente un caracter`n"
    triggerContent .= "`n"
    triggerContent .= "MyWhoosh.exe`n"

    FileAppend(triggerContent, dirTrigger . "\trigger.txt", "UTF-8")

    readmeContent := "Coloca aqui accesos directos (.lnk) de las aplicaciones`n"
    readmeContent .= "que quieres que se abran automaticamente cuando MyWhoosh este activo.`n"
    readmeContent .= "`n"
    readmeContent .= "Ejemplo: arrastra aqui el acceso directo de Spotify, Discord, etc.`n"

    FileAppend(readmeContent, dirLanzar . "\LEEME.txt", "UTF-8")
}
