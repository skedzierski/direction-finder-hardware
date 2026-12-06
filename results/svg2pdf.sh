#!/bin/bash

# Sprawdzenie, czy Inkscape jest zainstalowany w systemie
if ! command -v inkscape &> /dev/null; then
    echo "Błąd: Program 'inkscape' nie został znaleziony. Zainstaluj go przed uruchomieniem skryptu."
    exit 1
fi

echo "Rozpoczynam konwersję plików SVG do PDF..."
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
converted=0
failed=0
found=0

while IFS= read -r -d '' svg_file; do
    found=$((found + 1))
    relative_path="${svg_file#"$script_dir"/}"
    pdf_file="$script_dir/pdfs/${relative_path%.*}.pdf"
    pdf_dir="$(dirname -- "$pdf_file")"

    if [[ -e "$pdf_file" && ! "$svg_file" -nt "$pdf_file" ]]; then
        echo "Pomijam aktualny plik PDF: $pdf_file"
        continue
    fi

    echo "Konwertuję: $svg_file -> $pdf_file"
    if mkdir -p -- "$pdf_dir" &&
        inkscape "$svg_file" --export-area-drawing --export-filename="$pdf_file"; then
        converted=$((converted + 1))
    else
        echo "Wystąpił błąd podczas konwersji pliku: $svg_file"
        failed=$((failed + 1))
    fi
done < <(find "$script_dir" -type f -iname '*.svg' -print0)

echo "---------------------------------------"
echo "Zakończono! Pomyślnie przekonwertowano plików: $converted z $found"
if [ "$failed" -gt 0 ]; then
    echo "Nie udało się przekonwertować plików: $failed"
    exit 1
fi