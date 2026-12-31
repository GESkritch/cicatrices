# Parche 4.0 — interfaces compartidas (para trabajar en paralelo)

## Reglas para ayudantes
- Edita **solo** los archivos de tu encargo. Otros agentes editan otros archivos a la vez en la misma carpeta.
- No hagas commit ni push. No delegues. No publiques nada.
- No toques los datos del usuario (`%APPDATA%/Godot/app_userdata`): las pruebas cambian `chronicle.path`,
  `profile.path` y `hero_path` como hacen las existentes.
- Estilo: GDScript con tabuladores, nombres y comentarios en español como el código actual,
  `const X = preload(...)` (sin `class_name`), escenas creadas por código. Renderizador `gl_compatibility`
  (no existe `GeometryInstance3D.transparency`; para translúcidos usa `material_override` con transparencia).
- Godot: `G="$LOCALAPPDATA/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.8-stable_win64_console.exe"`
  - compilar: `"$G" --headless --path . --check-only -s res://src/x.gd`
  - prueba: `"$G" --headless --path . --fixed-fps 60 -s res://tests/test_x.gd`
  - Si ves errores de archivos que **no** son tuyos (otro los está cambiando), ignóralos y avisa al final.
- Datos nuevos ya escritos (léelos, no los cambies): `src/core/{moves,weapons,foes,levels,enemy_gen,boons,habits,profile,logros,pacts,shop,net_tables}.gd`, `src/actors/abilities.gd`.

## Fighter (`src/actors/fighter.gd`, lo está ampliando el director)
Campos nuevos: `attack_speed`, `reach_mult`, `vulnerable`, `move: Dictionary` (golpe fuerte/cargado de
`Moves.get_move`, o {}), `charge_t`, `burn_t`, `poison_t`.
Métodos: `windup_time()`, `active_time()`, `recover_time()`, `end_move()`, `try_heavy()`,
`charge_ratio() -> float` (0..1), `burn(dps, segundos, fuente)`, `poison(dps, segundos, fuente)`,
`_make_model(look) -> Node3D` (se puede redefinir), `net_flags() -> int`, `apply_flags(flags)`.
Existentes: `take_hit(attacker, amount, opts) -> "golpe"|"bloqueado"|"desvio"|"roto"|"esquivado"|"nada"`,
`stun`, `heal`, `die`, `is_alive`, `forward`, `face(dir, delta, speed)`, `can_hurt`, `shield`/`shield_t`
(escudo que absorbe), `buff_t` (+35 % de daño), `slow_t`, `knock` (empujón), `state`, `state_t`.
`opts`: `arma`, `rompe_guardia`, `empuje` (negativo = atrae), `sin_bloqueo`, `imparable`, `fuerte`, `habilidad`.
Foto de red (`net_state`): `[pos, rot_y, state, state_t, weapon_id, combo_step, swing_id, blocking, hp, max_hp,
st, flash_t, dodge_dir, react_anim, react_t, model_y, move_id, flags]` = 18; los enemigos añaden `special` = 19.
Banderas: `NetTables.FLAG_*`. Estado nuevo en `NetTables.STATES`: "carga".

## Modelos (`model.gd` y `beast_model.gd`, misma interfaz)
`setup(look)`, `equip(weapon_id, player_shield)`, `play(anim, speed)`, `replay()`,
`attack_pose(weapon_id, step, t, windup, active, recovery)`,
`attack_pose_move(move, t, windup, active, recovery)`, `charge_pose(move, k)` (k 0..1),
`overlay(hurt, telegraph, unblockable := false, extra := "")` con `extra` en `"", "cargado", "furia", "veneno", "fuego"`,
`set_ghost(on: bool)`, `_scars(lista)`, `position.y` para saltos.
`beast_model.gd` además: `look = {"bestia": "lobo"|"oso"|"jabali"|"rata"|"arana"|"cuervo"|"serpiente"|"mimico",
"color", "capitan", "comandante", "cicatrices", "tinte"?}`, `var altitude` (altura de vuelo, el cuervo),
`special_pose(special_id, state_t)`.

## Enemigos (`src/actors/enemy.gd`, lo está ampliando el director)
Existente: `data`, `tactics`, `rng`, `stage`, `kind()`, `rank()`, `is_named()`, `affix(id)`,
`start_special(id)` / `end_special(espera)` / `_special(delta) -> Vector3` / `_special_animation()` /
`special`, `special_cd`, `special_done`, `_behave(t, to, dist, delta)`, `keep_distance(to, dist, cerca, lejos)`,
`_react(t, dist)`, `_decide(to, dist, delta)`, `smite(at, radio, daño, empuje, sin_bloqueo)`,
`show_mark("disco", radio) | show_mark("franja", largo)`, `damage_mult` (daño base de especial: `N * damage_mult / 0.55`
como hacen los oficios actuales), `Levels.warning(stage)` para los avisos.
Nuevo: `var frenzied` (furia visible), `var ghost` (etéreo visible), `func untouchable() -> bool`
(redefinir: los golpes lo atraviesan), `don(id) -> bool`. `dress()` usa `beast_model.gd` si `Foes.is_beast(kind())`.
El director añadirá en `run.gd` los oficios a `JOBS` como `res://src/actors/foes/<tipo>.gd` (nombre del archivo =
id del tipo en `foes.gd`: lobo, oso, alimana, rata, jabali, arana, cuervo, serpiente, lancero, bombardero, furioso,
saqueador, abanderado, gargola, carcelero, arquero, custodio, segador, criomante, desangrador, coloso, espectro, mimico).
Nombres de especiales permitidos: los de `NetTables.SPECIALS`.

## Mundo (`run.gd`), disponible para actores (`world.`)
Existente: `fighters`, `players`, `level`, `lore`, `client`, `relay(nombre, args)`, `tell(p, texto)`,
`sparks(at, color, cantidad, velocidad)`, `shockwave(at, radio)`, `float_text(at, texto, color)`, `sound(nombre)`,
`nearest_player(pos)`, `player_in(celda)`, `may_attack(f)`, `may_shoot(f)`, `clear_line(a, b)`,
`safe_point(desde, hasta)`, `escape_point(f, desde)`, `hurt_allies(f, radio)`, `summon(maestro, n)`.
Nuevo (lo añade el director):
- `zone(at, radio, retraso, daño, hurt_all := false, source_id := "", efecto := "")`; efectos `"", "lento", "veneno", "fuego", "rayo"`.
- `patch(at, radio, segundos, dps, efecto, equipo)`: charco que dura (equipo 1 daña a jugadores, 0 a enemigos).
- `shoot(from, daño, ángulo := 0.0, tipo := "saeta")`: `"saeta", "flecha"` (rápida), `"brasa"` (estalla),
  `"jabalina"` (atraviesa), `"sol"` (grande, estalla), `"red"` (frena), `"roca"` (estalla y aturde).
- `beam(a, b, color)`: línea visible un instante.
- `allies_of(foe, radio) -> Array`: enemigos vivos cerca (sin contar jugadores ni a sí mismo).
- `steal_ash(p, cantidad) -> int` (cuánto robó) y `refund_ash(cantidad)` (devuelve a todos).
- `vanish(foe, texto)`: desaparece sin morir (no cuenta como baja ni queda en la memoria).
- `is_champion(f) -> bool` (comandante o bestia legendaria).

## Controles (`src/core/keys.gd`)
`Keys.ACTIONS = [[id, nombre, código, código_alternativo]]`. Ids: adelante, atras, izquierda, derecha, correr,
esquivar, atacar, fuerte, bloquear, fijar, hab1, hab2, hab3, hab4, frasco, usar, arma1, arma2, arma3,
mejora1, mejora2, mejora3. Código: tecla física (> 0) o `-botón_del_mouse`.
`Keys.matches(event, id) -> bool` (pulsación), `Keys.held(id) -> bool` (mantenida),
`Keys.label(id) -> String` corto ("Q", "Clic der.", "Lateral 1", "Espacio"), `Keys.set_binding(id, código)`
(si otro lo usaba, se intercambian), `Keys.reset()`. Se guardan en `Settings` clave "controles" (texto JSON).
Valores de fábrica: WASD, Shift, Espacio; atacar clic izq. (alt. J); fuerte V (alt. L; además el botón de bloquear
durante un ataque); bloquear clic der. (alt. K); fijar Tab (alt. clic central); hab1 Q (alt. lateral 1),
hab2 E (alt. lateral 2), hab3 R, hab4 F; frasco C (alt. H); usar G; armas 1 2 3; mejoras 4 5 6.

## HUD (`src/ui/hud.gd`)
Lo que ya llama `run.gd` se mantiene (`refresh(run, player, sala)`, `message`, `message_local`, `say`, `say_local`,
`banner`, `banner_local`, `hint`, `hint_busy`, `show_prompt`, `show_boss`, `show_target`, `minimap`).
Nuevo: `toast(titulo, texto)` (aviso de logro o premio). Del jugador lee: `abilities` (fury, cooldowns, flasks,
current), `slots`, `weapons`, `weapon_id`, `boons`, `offer` (ids; "$x" = artículo del mercader `Shop.DATA["x"]`,
precio `run.price_of(player, "x")`), `ash`, `move` (mientras dure un golpe fuerte, `move["nombre"]`),
`charge_ratio()`. Las teclas se muestran con `Keys.label(...)`.

## Sucesos del asalto (`src/world/events.gd`, nodo hijo de run)
`run.gd` hará: `events = Events.new(); events.run = self; add_child(events)` y llamará:
`build()` (tras mapa y cosas; también en invitados, determinista y solo visual),
`restore(datos)` y `spawn(vivos_guardados)` (solo anfitrión, tras los enemigos normales),
`state() -> Dictionary` (se guarda en el asalto como "eventos"),
`chest(p, id) -> bool` (antes del premio normal de un cofre; true = ya resuelto, p. ej. mímico),
`use(p) -> bool` (tecla usar), `prompt(p) -> String`, `buy(p, id)` (eligió "$id"), `price(p, id) -> int`,
`tick(delta)` (cada paso, anfitrión), `enemy_died(foe, killer)`, `lair_cell()` (celda de la cacería o null).
Del mundo puede usar: `map`, `things`, `fortress`, `hud`, `sfx`, `seed_text`, `level`, `players`, `player`,
`chronicle`, `profile`, `net`, `client`, `ready_done`, `dead`,
`_soldier(id, rng, tipo) -> datos`, `_spawn(datos, celda, desplazamiento, jefe := false) -> foe|null`,
`_entry(foe)`, `relay`, `tell`, `sparks`, `shockwave`, `float_text`, `sound`, `_next_offer(p)`, `_reward(cantidad)`,
`stat(p, clave, n := 1)`, `store()`. Las rejas de un desafío se avisan con `relay("rejas_reto", [celda, cerrar])`.
