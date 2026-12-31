#!/bin/sh
# Ejecuta todas las pruebas a la vez: sh probar.sh
G="$LOCALAPPDATA/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.8-stable_win64_console.exe"
[ -f "$G" ] || G=godot
tmp=$(mktemp -d)
for t in tests/test_*.gd; do
	n=$(basename "$t" .gd)
	( timeout 90 "$G" --headless --fixed-fps 60 --path . -s "res://$t" > "$tmp/$n" 2>&1 || echo "PRUEBA_FALLIDA" >> "$tmp/$n" ) &
done
wait
fail=0
for f in "$tmp"/*; do
	echo "== $(basename "$f")"
	grep -v -E "^Godot Engine|^$|^ +at:|^WARNING|leaked" "$f" | head -n 14
	grep -q -E "PRUEBA_FALLIDA|SCRIPT ERROR" "$f" && fail=1
done
rm -rf "$tmp"
[ $fail = 0 ] && echo "TODO BIEN" || echo "HAY FALLOS"
exit $fail
