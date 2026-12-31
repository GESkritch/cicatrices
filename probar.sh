#!/bin/sh
# Ejecuta las pruebas: sh probar.sh
G="$LOCALAPPDATA/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.8-stable_win64_console.exe"
[ -f "$G" ] || G=godot
fail=0
for t in tests/*.gd; do
	echo "== $t"
	out=$("$G" --headless --fixed-fps 60 --path . -s "res://$t" 2>&1) || fail=1
	echo "$out" | grep -v "^Godot Engine" | tail -n 8
	echo "$out" | grep -q "SCRIPT ERROR" && fail=1
done
[ $fail = 0 ] && echo "TODO BIEN" || echo "HAY FALLOS"
exit $fail
