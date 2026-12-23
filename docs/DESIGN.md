# Karakuri: Corazón de Cuerda — diseño y contrato técnico

Juego original de mundo abierto, 3D en tercera persona, con combates tácticos por turnos.
Todo nombre, diseño, texto y sonido es propio. No se admiten referencias a franquicias existentes.

## Premisa
En **Shiokaze**, ciudad de canales junto al mar, la gente convive con los *karakuri*: autómatas
artesanales que se mueven gracias a un **kokoro**, un corazón de vidrio con carácter propio al que hay
que darle cuerda a mano. Hace diez años, a las 11:11, el Gran Reloj del faro se detuvo. Esa noche
desapareció Aya, relojera y madre del protagonista. Hoy vivís con tu abuela Hisa en el taller
**Tres Campanadas**. La **Copa Marea Alta** promete a quien la gane el honor de darle cuerda al Gran Reloj.

La empresa **Perpetua**, dirigida por Kagami Enjo, vende kokoros que nunca necesitan cuerda. Funcionan
porque drenan a los demás. Sus karakuri, los **Silentes**, no tienen voz.
Giro: el Gran Reloj es un karakuri gigante y Aya lo detuvo desde adentro para que Perpetua no pudiera
drenar a la ciudad entera. Final: la ciudad le da cuerda entre todos.

Amigos: **Rin Kurose** (mensajera, inventa atajos, karakuri Tsubame) y **Tobi Hamada** (hijo de la
cocinera de ramen, bonachón, karakuri Kamado). Rival: **Sora Ibuki** (perfeccionista, karakuri Shirasagi).

## Karakuri
Cinco piezas: `head`, `torso`, `arm_r`, `arm_l`, `legs`. Pierde quien se queda sin `torso`.
Una pieza en 0 queda rota: no puede usar su acción. El daño persiste al salir del combate.
Lenguaje visual: juguete artesanal de laca, cerámica y latón; **llave de cuerda en la espalda**, ventanita
circular de vidrio en el pecho con el kokoro brillando, cara de máscara lisa con ojos simples.
Nada de cascos con cuernos, insectos ni cañones en la cabeza.
Iniciales: **Tsubame** (golondrina, ligera, índigo y crema), **Kamado** (tetera, pesada, bermellón y
hierro), **Hanabi** (farol de fuegos artificiales, a distancia, verde azulado y coral).

## Combate
Línea de tiempo por velocidad. Recurso: **cuerda** (0 a 6). Cada acción cuesta cuerda; "Dar cuerda" recupera 3.
Elementos: `golpe` > `disparo` > `corte` > `golpe` (x1.35 / x0.75); `chispa` es neutral y quita cuerda.
Se elige blanco y pieza. El jugador maneja su karakuri; los amigos actúan solos.

## Progresión
Nivel de pieza (máx. 10), de kokoro (máx. 15, desbloquea habilidad a nivel 1, 5 y 10) y de artesano (máx. 30).
Moneda: **ryo**. Reparar cuesta según daño; la abuela Hisa repara gratis hasta el 50 %, así nunca hay bloqueo.

## Guardado
Desde el menú de pausa en cualquier momento de la exploración, 3 ranuras más autoguardado tras cada combate.
Durante un combate no se guarda.

## Dirección de arte
Mediodía de verano, anime pintado: cielo cian con nubes grandes, sombras azul lavanda, contornos oscuros finos.
Paleta: tinta `1f2440`, índigo `34508c`, mar `2f9fa8`, crema `f6ead2`, bermellón `e2543b`, coral `f58f6c`,
hoja `6fae58`, latón `c9984a`, madera `8a5a3c`. Hitos: faro con el Gran Reloj, teleférico, canal, puentes, santuario.
Interfaz: papel crema, tinta y sellos bermellón, esquinas rectas con muescas de engranaje.

## Arquitectura
`src/domain` reglas puras (RefCounted, sin nodos) · `src/application` casos de uso · `src/infrastructure`
archivos · `src/presentation` nodos. Las dependencias apuntan solo hacia el dominio. Contenido en `data/*.json`.

## Contratos entre módulos
Familias de piezas: `tsubame`, `kamado`, `hanabi`, `shirasagi` (garza), `komainu` (perro guardián de piedra),
`kitsune` (máscara de zorro), `namazu` (pez gato y tambor), `silente` (porcelana lisa, sin llave).

`KarakuriModel` (Node3D, `src/presentation/actors/karakuri_model.gd`)
- `build(families: Dictionary, kokoro_color: Color)`; clave slot, valor familia. Altura aproximada 1.1 m.
- `play(anim: String)`: idle, walk, melee, ranged, guard, hit, wind, defeat, victory. Señal `anim_finished(anim)`.
- `set_broken(slot: String, broken: bool)` · `slot_position(slot: String) -> Vector3` (global).

`HumanModel` (Node3D, `src/presentation/actors/human_model.gd`)
- `build(look: Dictionary)`: `skin`, `hair_color`, `top_color`, `bottom_color`, `shoes_color` (hex);
  `hair` (corto, melena, coleta, rodete, puntas, rapado), `top` (haori, campera, delantal, uniforme),
  `hat` (ninguno, gorra, sombrero_paja, vincha), `accessory` (ninguno, bufanda, mochila, anteojos). Altura 1.6 m.
- `play(anim)`: idle, walk, run, talk, wave, cheer.

`CityBuilder` (Node3D, `src/presentation/world/city_builder.gd`)
- `build()`: geometría con colisiones, mar, cielo y vegetación. `point(id: String) -> Transform3D`, `has_point(id)`.
- Puntos: `spawn`, `taller`, `bazar`, `boutique`, `clinica`, `plaza`, `estadio`, `muelle`, `santuario`, `faro`,
  `teleferico`, `ramen` y `npc_01` … `npc_16`. `routes() -> Array[PackedVector3Array]` para peatones.
- `map_shapes() -> Array[Dictionary]`: `{kind: "road|water|building|park", rect: Rect2}` para el minimapa.
Frente de todo modelo: **-Z**. Unidades en metros.

### Pantallas y servicios
Autoloads: `Game` (`session`, `catalog`, `saves`, `start_new`, `load_slot`, `save_slot`, señales `changed`, `notice`) y
`Audio` (`play(sound)`: move, accept, cancel, buy, equip, repair, hit, heavy_hit, miss, break, wind, guard, skill, victory,
defeat, level_up, step, talk · `music(theme)`: title, city, battle, boss, final, ending, "" para silencio).

Toda pantalla es un `Control` a pantalla completa creado con `.new()`, con navegación completa por foco (teclado y
joystick), mouse opcional, `ui_cancel` para volver y señal `closed`. Carpeta `src/presentation/ui/`:
- `TitleScreen`: señales `new_game`, `load_requested(slot)`, `quit_requested`.
- `CreationScreen`: nombre, apariencia con modelo 3D, kokoro y uno de tres karakuri. Señal `finished(name, look, kokoro_id, starter)`.
- `WorkshopScreen`: piezas y kokoro equipados, inventario, comparación, niveles.
- `ShopScreen`: `open(kind)` con `bazar` (piezas y kokoros, comprar y vender) o `boutique` (ropa con prueba 3D).
- `ClinicScreen` · `PauseScreen` (continuar, guardar, cargar, controles, opciones, salir; señal `action(id)`) · `JournalScreen` (misiones, elegir la que se sigue).
- `DialogueBox`: `play(lines: Array)`, líneas `[orador, texto]`, reemplaza `{nombre}`; señal `finished`; `ask(text, options) -> int` con await.
- `Hud`: `setup(map_shapes)`, `update_player(position, yaw)`, `set_markers(Array[{position, kind}])`, `set_prompt(text)`, `set_objective(title, text, distance)`, `toast(text)`.
- `ResultsScreen`: `open(report)`.

`BattleScene` (Node3D, `src/presentation/battle/battle_scene.gd`): `start(rival_id: String, seed: int)`, señal `finished(report: Dictionary)`.
