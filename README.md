# Cicatrices

Roguelite de acción 3D en tercera persona, hecho con Godot 4.8 y GDScript.
Asaltas fortalezas y sus capitanes te recuerdan.

## Jugar en Windows (sin instalar nada)

1. Descarga [Cicatrices.exe](https://github.com/GESkritch/cicatrices/releases/latest) y ábrelo.
2. Si Windows muestra «Windows protegió su PC», pulsa **Más información → Ejecutar de todas formas** (el programa no está firmado).

### Actualizar

Al abrir, el menú avisa si hay una versión nueva. En **Buscar actualizaciones** se ven las notas
del parche; solo se actualiza si pulsas **Actualizar juego**. La partida no se pierde.

## La campaña

- Son 10 niveles. Cada victoria sube uno: enemigos más duros y nuevos tipos (escuderos, asesinos,
  portabrasas, verdugos, hechiceros, chamanes, nigromantes, caballeros oscuros) y élites con poderes.
- La fortaleza cambia de aire cada tres niveles.
- **Te recuerdan:** quién te venció, a quién heriste y cómo peleas. El que escapa les cuenta a los demás
  tus costumbres y el comandante aprende de ti mientras peleas.
- Los capitanes a veces pelean entre ellos; un soldado que te mate (o que tumbe al comandante) asciende.
- Hay cofres, pergaminos, jarrones, fuentes y un altar de ceniza.

## La Forja

La ceniza que ganas compra mejoras que se quedan para siempre. Ahí eliges tus 3 armas y 4 habilidades;
al subir de nivel se abren dagas gemelas, hacha de verdugo, guadaña y 5 habilidades más.

## Jugar con amigos (hasta 4)

Todos necesitan la misma versión.

1. Uno elige **Jugar con amigos → Crear sala**.
2. **Mismo wifi:** los demás eligen **Unirme** y la sala aparece sola en la lista.
3. **Casas distintas:** el anfitrión pulsa **Copiar invitación** (empieza con `CZ-`), la envía, y los demás la pegan en **Unirme**.
4. El anfitrión pulsa **Empezar asalto**.

- Si desde otra casa no conecta, el router no dejó abrir el paso: instalen todos
  [Tailscale](https://tailscale.com) o [Radmin VPN](https://www.radmin-vpn.com) y vuelvan a crear la sala.
- Si Windows pregunta por el cortafuegos, pulsa **Permitir** (UDP 24565 y 24566).
- Quien va por detrás del anfitrión pelea, en esa partida, con las mejoras de combate del anfitrión; y cada victoria le sube como mucho un nivel.
- Se juega con la crónica del anfitrión. Si uno cae, otro lo levanta quedándose a su lado.

## Controles

| Tecla | Acción |
|---|---|
| W A S D, ratón | moverse y mirar |
| Shift | correr |
| Clic izquierdo (o J) | atacar; repite para combinar |
| Clic derecho (o K) | bloquear; justo antes del golpe = desvío |
| Espacio | esquivar |
| Tab o botón central | fijar enemigo |
| 1 2 3 | tus tres armas |
| Q E R F | tus cuatro habilidades (gastan Furia) |
| H | frasco de cura (se rellena en las fuentes) |
| 4 5 6 | elegir una mejora |
| G | abrir cofres, leer pergaminos, usar el altar |
| C | copiar la semilla |
| M | música sí/no |
| Esc | pausa |

El enemigo brilla en rojo antes de atacar. Si brilla en violeta, no se bloquea: esquiva.

## Fluidez

En **Opciones → Fotogramas**, «según tu pantalla» sigue al monitor (60, 120, 144...). Si el equipo no llega
a 60, el juego baja solo algunos detalles. También está **Calidad gráfica: baja**.

## Abrir el proyecto para programar

```
winget install GodotEngine.GodotEngine
git clone https://github.com/GESkritch/cicatrices.git
```

Luego doble clic en `Jugar.bat`, o abre `project.godot` con Godot.
La primera vez, Godot tarda un poco en importar los modelos.

La partida se guarda en `%APPDATA%\Godot\app_userdata\Cicatrices\`.

| Carpeta | Qué hay |
|---|---|
| `src/core` | reglas sin 3D: semillas, mapa, niveles, enemigos, memoria, armas, perfil |
| `src/actors` | combatiente base, jugador, enemigos, jefe, habilidades y modelos |
| `src/world` | construcción de la fortaleza, adornos y reglas del asalto |
| `src/net` | partida en sala |
| `src/ui`, `src/main.gd` | pantallas, sonidos y menús |
| `tests` | pruebas automáticas (`sh probar.sh` en Git Bash) |

## Créditos

Modelos 3D de [Kay Lousberg (KayKit)](https://kaylousberg.com), licencia CC0: aventureros, esqueletos y mazmorra.
Las licencias están en `assets/kaykit`. Los sonidos los genera el propio juego y la música
es original, compuesta con `python tools/musica.py`.
