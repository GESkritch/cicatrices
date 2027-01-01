#!/bin/sh
# Ejecuta todas las pruebas: sh probar.sh
G="$LOCALAPPDATA/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.8-stable_win64_console.exe"
[ -f "$G" ] || G=godot
tmp=$(mktemp -d)
export G tmp
una='n=$(basename "$1" .gd); timeout 150 "$G" --headless --fixed-fps 60 --path . -s "res://$1" > "$tmp/$n" 2>&1 || echo "PRUEBA_FALLIDA" >> "$tmp/$n"'
# Las de red abren otras copias del juego: van aparte, para que la carga no las haga fallar.
( for t in tests/test_coop.gd tests/test_pvp.gd tests/test_sala.gd; do sh -c "$una" _ "$t"; done ) &
# Las demás, de 12 en 12 y las más largas primero.
largas="tests/test_oficios.gd tests/test_duelos.gd tests/test_personaje.gd tests/test_niveles.gd tests/test_eventos.gd tests/test_caos.gd tests/test_sucesos.gd"
{ printf '%s\n' $largas; ls tests/test_*.gd | grep -v -E "test_(coop|pvp|sala|oficios|duelos|personaje|niveles|eventos|caos|sucesos)\.gd"; } |
	xargs -P 12 -I{} sh -c "$una" _ {}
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
