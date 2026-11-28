#!/bin/bash

# Script para organizar ~/Descargas en categorías
# Uso: ./ordenar_descargas.sh [opciones]
# Opciones:
#   -y  : no preguntar, sobrescribir siempre
#   -n  : no preguntar, nunca sobrescribir (los duplicados se renombran)
#   -r  : modo recursivo (también ordena los archivos dentro de subcarpetas)
# Sin flags: pregunta por cada duplicado

DIR="/home/Descargas"
LOG="$DIR/.registro_organizacion.log"
SOBRESCRIBIR=""
RECURSIVO=""

while getopts "ynr" opt; do
    case "$opt" in
        y) SOBRESCRIBIR="si" ;;
        n) SOBRESCRIBIR="no" ;;
        r) RECURSIVO="si" ;;
    esac
done
shift $((OPTIND - 1))
registrar() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $(realpath -- "$1") -> $(realpath -- "$2")" >> "$LOG"
}
mover() {
    local origen="$1" destino="$2"

    if [[ ! -e "$destino/$(basename "$origen")" ]]; then
        mv -v -- "$origen" "$destino/"
        registrar "$origen" "$destino/$(basename "$origen")"
        return
    fi


    case "$SOBRESCRIBIR" in
        si)
            mv -v -- "$origen" "$destino/"
            registrar "$origen" "$destino/$(basename "$origen")"
            return
            ;;
        no) ;;
        *)
            echo ""
            echo "Ya existe: $destino/$(basename "$origen")"
            read -rp "   ¿[s]obrescribir, [r]enombrar o [s]altar? (s/r/n) — [a] de aquí en adelante renombrar: " resp
            case "$resp" in
                s*|S*)
                    mv -v -- "$origen" "$destino/"
                    registrar "$origen" "$destino/$(basename "$origen")"
                    return
                    ;;
                a*|A*) SOBRESCRIBIR="no" ;;
                n*|N*) registrar "$origen" "SALTADO (duplicado)"; return ;;
                *)     registrar "$origen" "SALTADO (duplicado)"; return ;;
            esac
    esac


    local base nombre ext i=1
    base="$(basename "$origen")"
    nombre="${base%.*}"
    ext="${base##*.}"
    if [[ "$nombre" == "$ext" ]]; then
        nombre="$base"; ext=""
    fi
    while [[ -e "$destino/$nombre.$i.$ext" ]]; do
        ((i++))
    done
    if [[ -n "$ext" ]]; then
        mv -v -- "$origen" "$destino/$nombre.$i.$ext"
        registrar "$origen" "$destino/$nombre.$i.$ext"
    else
        mv -v -- "$origen" "$destino/$nombre.$i"
        registrar "$origen" "$destino/$nombre.$i"
    fi
}


clasificar() {
    local f="$1"
    [[ -d "$f" ]] && return
    [[ "$f" == "$(basename "$0")" || "$f" == ".registro_organizacion.log" ]] && return

    local lower
    lower=$(echo "$f" | tr '[:upper:]' '[:lower:]')

    case "$lower" in
        *.log)                                                            mover "$f" "Archivos/logs" ;;
        *.tar.gz|*.tgz|*.zip|*.rar|*.7z|*.tar.bz2|*.gz|*.bz2|*.xz)       mover "$f" "Archivos/otros" ;;
        *.pdf)                                                            mover "$f" "Documentos/pdf" ;;
        *.doc|*.docx|*.odt|*.xls|*.xlsx|*.ods|*.ppt|*.pptx|*.odp|*.csv)  mover "$f" "Documentos/office" ;;
        *.png|*.jpg|*.jpeg|*.gif|*.webp|*.svg|*.bmp|*.tiff)              mover "$f" "Imagenes" ;;
        *.deb|*.rpm|*.apk|*.appimage|*.snap|*.flatpak|*.tar.xz)          mover "$f" "Programas/paquetes" ;;
        *.sh|*.run|*.bin|*.exe|*.py)                                      mover "$f" "Programas/ejecutables" ;;
        *)                                                                mover "$f" "Archivos/otros" ;;
    esac
}

cd "$DIR" || exit 1

mkdir -p Archivos/logs Archivos/otros \
         Imagenes \
         Documentos/office Documentos/pdf \
         Programas/paquetes Programas/ejecutables

if [[ -n "$RECURSIVO" ]]; then
    shopt -s globstar nullglob nocaseglob
    for f in **/*.*; do
        case "$f" in
            Archivos/*|Imagenes/*|Documentos/*|Programas/*) continue ;;
        esac
        clasificar "$f"
    done
else
    shopt -s nullglob nocaseglob
    for f in *.*; do
        clasificar "$f"
    done
fi

echo "Directorio organizado."
[[ -f "$LOG" ]] && echo "Registro de movimientos guardado en: $LOG"
