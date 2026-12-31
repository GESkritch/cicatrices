# Cicatrices

Roguelite de acción 3D en tercera persona, hecho con Godot 4.8 y GDScript.
Asaltas una fortaleza y sus capitanes te recuerdan.

## Jugar en Windows (sin instalar nada)

1. Entra en la sección **Releases** de este repositorio (con tu cuenta de GitHub).
2. Descarga `Cicatrices.exe` y ábrelo.
3. Si Windows muestra «Windows protegió su PC», pulsa **Más información → Ejecutar de todas formas** (el programa no está firmado).

### Actualizar

Al abrir, el menú muestra tu versión y comprueba si hay una nueva. Si la hay, aparece
**Actualizar**: descarga, reemplaza el `.exe` y lo vuelve a abrir. La partida no se pierde.

Como el repositorio es privado, para esto el PC necesita [GitHub CLI](https://cli.github.com)
con tu sesión (`winget install GitHub.cli` y `gh auth login`). Sin eso, el menú ofrece
**Abrir página de descargas**.

## Abrir el proyecto para programar

```
winget install GodotEngine.GodotEngine
git clone https://github.com/GESkritch/cicatrices.git
```

Luego doble clic en `Jugar.bat`, o abre `project.godot` con Godot.
La primera vez, Godot tarda un poco en importar los modelos.

## Controles

| Tecla | Acción |
|---|---|
| W A S D, ratón | moverse y mirar |
| Shift | correr |
| Clic izquierdo (o J) | atacar; repite para combinar |
| Clic derecho (o K) | bloquear; justo antes del golpe = desvío |
| Espacio | esquivar |
| Tab o botón central | fijar enemigo |
| 1 2 3 | espada, martillo, lanza |
| Q | Rompefilas: onda que daña y aturde alrededor (35 de Furia) |
| E | Remate: ejecuta a un enemigo muy herido o aturdido (45) |
| R | Carga del cuervo: te lanzas sobre el enemigo (30) |
| F | Saeta espectral: disparo que aturde (20) |
| M | música sí/no |
| C | copiar la semilla |
| Esc | pausa |

La barra naranja es la **Furia**: sube al golpear, al recibir golpes y sobre todo al desviar.
El comandante no muere de un remate: pierde una buena parte de su vida.

## Cómo probar cada etapa

1. **Moverse y pelear.** Pulsa *Nuevo asalto*. Prueba las 3 armas contra los primeros enemigos. El enemigo se ilumina en rojo antes de pegar: bloquea o esquiva.
2. **Mapas.** Escribe una semilla (por ejemplo `HOLA`), recorre la fortaleza y repite con la misma: las salas son iguales. El cuadro rojo del minimapa es el jefe.
3. **Enemigos.** Fija uno con Tab para ver nombre, personalidad y relaciones. Descubres su fortaleza y debilidad al golpearlo. Menú *Los capitanes* para verlos todos.
4. **Memoria y muerte.** Hiere a un capitán (con nombre sobre la cabeza) y huye, o déjate matar. En el siguiente asalto, quien te mató manda, habla de lo que pasó, lleva cicatrices y pelea distinto. Mira *Historial*.
5. **Jefe y menús.** Llega a la sala del comandante. Las marcas rojas del suelo no se bloquean. Prueba la pausa, *Guardar y salir* y *Continuar asalto*.

La semilla fija el mapa y los soldados. Los capitanes, el comandante y los añadidos de la fortaleza (trampas, barricadas, más guardias) dependen de tu crónica.

La partida se guarda en `%APPDATA%\Godot\app_userdata\Cicatrices\cronica.json`.

## Código

| Carpeta | Qué hay |
|---|---|
| `src/core` | reglas sin 3D: semillas, mapa, enemigos, relaciones, memoria, armas |
| `src/actors` | combatiente base, jugador, enemigo, jefe y su modelo 3D |
| `src/world` | construcción de la fortaleza y reglas del asalto |
| `src/ui`, `src/main.gd` | pantalla, sonidos y menús |
| `tests` | pruebas automáticas (`sh probar.sh` en Git Bash) |

Las mismas semillas y la misma crónica dan el mismo mapa, enemigos y decisiones al azar.
El combate en sí depende de lo que hagas en cada momento.

## Créditos

Modelos 3D de [Kay Lousberg (KayKit)](https://kaylousberg.com), licencia CC0: aventureros, esqueletos y mazmorra.
Las licencias están en `assets/kaykit`. Los sonidos los genera el propio juego y la música
es original, compuesta con `python tools/musica.py`.
