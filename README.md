# AHK Sticky Launcher

**AHK Sticky Launcher** es un script para AutoHotkey v2 que lanza y
cierra automáticamente aplicaciones en función de qué procesos estén
activos en el sistema.

La idea: cuando abres un programa concreto, se lanzan automáticamente
otras apps asociadas; cuando lo cierras, se cierran solo las que el
script abrió.

------------------------------------------------------------------------

## ✨ Características

-   🔍 Monitoriza procesos cada segundo
-   🎯 Soporta patrones con comodines (`*` y `?`)
-   📁 Configuración basada en carpetas (sin editar el script)
-   🚀 Lanza apps solo si no estaban ya abiertas
-   🧹 Cierra únicamente las apps que abrió el script
-   🪟 Detecta procesos con y sin ventana (fallback WMI)
-   🔄 Recarga rápida desde el icono de bandeja
-   🧠 Compatible con accesos directos `.lnk`

------------------------------------------------------------------------

## 📦 Requisitos

-   AutoHotkey v2.0 o superior\
-   Windows

------------------------------------------------------------------------

## 🗂️ Estructura de carpetas

El script usa la carpeta:

    %USERPROFILE%\AHK Sticky Launcher\

Dentro debes crear grupos con esta estructura:

    <NombreGrupo>\
      Al lanzar esto\
        trigger.txt
      Lanza esto\
        App1.lnk
        App2.lnk

------------------------------------------------------------------------

## 🧩 Cómo funciona

### 🔹 Activación

Cada segundo el script:

1.  Comprueba si hay procesos activos que coincidan con los triggers.
2.  Si un grupo pasa de inactivo → activo:
    -   Lanza las apps de **"Lanza esto"**
    -   Solo las que no estuvieran ya abiertas.
3.  Si pasa de activo → inactivo:
    -   Cierra **solo** las apps que el script abrió.

------------------------------------------------------------------------

## 📝 Triggers (Al lanzar esto)

En esta carpeta puedes poner:

### ✅ Archivos `.txt`

Un patrón por línea. Soporta:

-   `*` → cualquier cadena
-   `?` → un carácter

Ejemplos:

    MyWhoosh.exe
    *Whoosh*
    my_app_?.exe

Las líneas que empiezan por `;` se ignoran.

------------------------------------------------------------------------

### ✅ Accesos directos `.lnk`

También puedes poner accesos directos a ejecutables.\
El script resolverá automáticamente el `.exe` destino.

------------------------------------------------------------------------

## 🚀 Apps a lanzar (Lanza esto)

Aquí debes colocar **accesos directos `.lnk`** de las aplicaciones que
quieres abrir/cerrar automáticamente.

⚠️ Importante: usa accesos directos, no ejecutables directos.

------------------------------------------------------------------------

## 🔄 Comportamiento inteligente

El script **NO molesta al usuario**:

-   ✅ Si la app ya estaba abierta → no la cierra después\
-   ✅ Si la abrió el script → sí la cierra al desactivarse\
-   ✅ Cierre elegante primero (`WinClose`)\
-   ✅ Forzado solo si es necesario (`WinKill`)

------------------------------------------------------------------------

## 🧪 Primera ejecución

Si la carpeta base no existe, el script:

1.  Te preguntará si quieres crear un ejemplo.
2.  Generará una configuración de muestra.
3.  Solo tendrás que editarla a tu gusto.

------------------------------------------------------------------------

## 🖥️ Bandeja del sistema

El script se queda residente con icono en la bandeja.

Opciones disponibles:

-   **Recargar** → recarga configuración
-   **Salir** → cierra el script

------------------------------------------------------------------------

## 💡 Ejemplo de uso

Quieres que al abrir **MyWhoosh** se lancen:

-   Spotify\
-   Discord

Estructura:

    AHK Sticky Launcher\
      MyWhoosh\
        Al lanzar esto\
          trigger.txt  → MyWhoosh.exe
        Lanza esto\
          Spotify.lnk
          Discord.lnk

Resultado:

-   Abres MyWhoosh → se abren Spotify y Discord\
-   Cierras MyWhoosh → se cierran solo si el script los abrió

------------------------------------------------------------------------

## 🛠️ Notas técnicas

-   Intervalo de monitorización: **1 segundo**
-   Matching de procesos:
    -   Primero por ventanas (`WinGetList`)
    -   Fallback por WMI (`Win32_Process`)
-   Regex generado automáticamente desde wildcards
-   Estado de grupos mantenido en memoria

------------------------------------------------------------------------

## ⚠️ Limitaciones

-   Solo Windows
-   Requiere accesos directos `.lnk` para las apps a lanzar
-   No detecta correctamente apps UWP muy restringidas (limitación de
    Windows)

------------------------------------------------------------------------

## ❤️ Live Coding Disclaimer

This project was created during live coding.\
It may contain rough edges, experimental logic, or areas for
improvement.

Use at your own risk and feel free to adapt it to your needs.
