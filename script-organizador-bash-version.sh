#!/bin/bash
# Uso: chmod +x ordenar_descargas.sh && ./ordenar_descargas.sh
# Opciones:
#   -y  : no preguntar, sobrescribir siempre
#   -n  : no preguntar, nunca sobrescribir (los duplicados se renombran)

DIR="/home/Descargas"
SOBRESCRIBIR=""
while getopts "yn" opt; do
    case "$opt" in
        y) SOBRESCRIBIR="si" ;;
        n) SOBRESCRIBIR="no" ;;
    esac
done
shift $((OPTIND - 1))

# Función para mover archivos gestionando duplicados
mover() {
    local origen="$1" destino="$2"

    if [[ ! -e "$destino/$(basename "$origen")" ]]; then
        mv -v -- "$origen" "$destino/"
        return
    fi

    # Ya existe un archivo con el mismo nombre en destino
    case "$SOBRESCRIBIR" in
        si) mv -v -- "$origen" "$destino/"; return ;;
        no) ;;
        *)
            echo ""
            echo "⚠️  Ya existe: $destino/$(basename "$origen")"
            read -rp "   ¿[s]obrescribir, [r]enombrar o [s]altar? (s/r/n): " resp
            case "$resp" in
                s*|S*) mv -v -- "$origen" "$destino/" ; return ;;
                a*|A*) SOBRESCRIBIR="no" ;;           # renombrar todos a partir de ahora
            esac
    esac

    # Renombrar añadiendo un número: foto.jpg -> foto.1.jpg
    local base nombre ext i=1
    base="$(basename "$origen")"
    nombre="${base%.*}"
    ext="${base##*.}"
    if [[ "$nombre" == "$ext" ]]; then   # el archivo no tenía extensión
        nombre="$base"; ext=""
    fi
    while [[ -e "$destino/$nombre.$i.$ext" ]]; do
        ((i++))
    done
    if [[ -n "$ext" ]]; then
        mv -v -- "$origen" "$destino/$nombre.$i.$ext"
    else
        mv -v -- "$origen" "$destino/$nombre.$i"
    fi
}

cd "$DIR" || exit 1

# Crear la estructura de carpetas
mkdir -p Archivos/logs Archivos/otros \
         Imagenes \
         Documentos/office Documentos/pdf \
         Programas/paquetes Programas/ejecutables

shopt -s nullglob nocaseglob

for f in *.*; do
    [[ "$f" == "$(basename "$0")" ]] && continue
    [[ -d "$f" ]] && continue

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
done

echo "✅ Directorio organizado."
