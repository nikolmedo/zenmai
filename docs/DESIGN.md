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

Amigos: **Rin Kurose** (mensajera, inventa atajos, karakuri Vector) y **Tobi Hamada** (hijo de la
cocinera de ramen, bonachón, karakuri Bastión). Rival: **Sora Ibuki** (perfeccionista, karakuri Lanza).

## Karakuri
Cinco piezas: `head`, `torso`, `arm_r`, `arm_l`, `legs`. Pierde quien se queda sin `torso`.
Una pieza en 0 queda rota: no puede usar su acción. El daño persiste al salir del combate.
Lenguaje visual: **robots de combate mecánicos**, compactos y heroicos, de anime de robots. Placas de blindaje facetadas con
biseles, líneas de panel, tornillos y rejillas; marco interno gris oscuro visible en cuello, codos, cintura y rodillas;
pistones, articulaciones de bola y manos con dedos. Casco con visor u ojos ópticos luminosos, hombreras, antebrazos-arma,
piernas robustas con pies blindados. Dos colores fuertes por familia más metal. El kokoro brilla en un núcleo hexagonal
del pecho y la llave de cuerda es una pieza mecánica pequeña en la mochila dorsal.
Evitar: formas de juguete tradicional, cerámica, faroles, teteras, máscaras de teatro, cuerpos redondos o lisos.
Todo diseño es original: sin cuernos de escarabajo o ciervo, sin cañones sobre la cabeza, sin V-fin, sin robot amarillo.
Familias (id interno → nombre visible): `tsubame` → **Vector** (interceptor, azul cobalto y blanco), `kamado` → **Bastión**
(blindado pesado, rojo y grafito), `hanabi` → **Salva** (artillero, verde azulado y naranja), `shirasagi` → **Lanza** (duelista,
blanco y celeste), `komainu` → **Coloso** (demoledor, verde oliva y acero), `kitsune` → **Espectro** (sigilo, violeta y gris
claro), `namazu` → **Dínamo** (eléctrico, petróleo y lima), `silente` → **Silente** (negro y blanco, una ranura óptica, sin llave).
Iniciales: Vector (ligero), Bastión (pesado), Salva (a distancia).

## Combate
Línea de tiempo por velocidad. Recurso: **cuerda** (0 a 6). Cada acción cuesta cuerda; "Dar cuerda" recupera 3.
Elementos: `golpe` > `disparo` > `corte` > `golpe` (x1.35 / x0.75); `chispa` es neutral y quita cuerda.
Se elige blanco y pieza. El jugador maneja su karakuri; los amigos actúan solos.
Cada pieza tiene su precisión (`Battle.AIM`) y cada brazo sano cubre el torso (`COVER`). Romper una pieza da 2 de cuerda
y atrasa medio turno al rival. Quien se queda sin armas todavía tiene el Topetazo, así ningún duelo se traba.
En la calle, el ganador se queda con una pieza que rompió y no tenía.

## Progresión
Nivel de pieza (máx. 10), de kokoro (máx. 15, desbloquea habilidad a nivel 1, 5 y 10) y de artesano (máx. 30).
Moneda: **ryo**. Reparar cuesta según daño; la abuela Hisa repara gratis hasta el 50 %, así nunca hay bloqueo.

## Exploración
30 engranajes sueltos (`GearHunt.SPOTS`, generados por `tools/gear_spots.gd`; el orden queda en la partida guardada: no se
cambia después de publicar). Cada diez, una pieza. El rickshaw a cuerda une las paradas ya visitadas.
Pasos de misión: `talk`, `battle`, `find` (engranajes) y `deliver` (entrega contra reloj; si se acaba, se vuelve a buscar).

## Guardado
Desde el menú de pausa en cualquier momento de la exploración, 3 ranuras más la ranura automática.
`GameState.autosave` empieza en `ASK`: nada se guarda solo hasta que la persona acepta, y se le pregunta tras el primer
duelo. Todo guardado automático pasa por `Game.autosave()`, que relee el archivo y emite `autosaved(ok)`; `UiSaveBadge`
muestra el engranaje mientras guarda y luego la tilde o la cruz. Durante un combate no se guarda.

## Dirección de arte
Guía pedida por el usuario. Fija **cómo se dibuja**, no qué se dibuja: robots, personajes, ciudad, tiendas, carteles,
marcas e interfaz son propios de Karakuri. No se usan nombres, siluetas ni logotipos de Medabots ni de otros juegos.

- **Render:** anime 3D NPR con cel-shading nítido. Dos o tres bandas duras: base, sombra media y luz de borde afilada.
  Sin degradés fotorrealistas ni microtexturas PBR ruidosas.
- **Contornos:** finos, limpios y oscuros, carbón cálido `2b2430`, nunca negro puro. Marcados en personajes y robots;
  en el fondo se afinan y se funden con la distancia por perspectiva atmosférica.
- **Luz y color:** mediodía soleado, cielo cian vibrante y nubes pintadas. Entorno algo desaturado (grises cálidos, ladrillo
  apagado, verdes suaves) para que resalten protagonistas y robots (amarillo, naranja, rojo, azul, blanco metálico).
  Sombras azul grisáceo, ya no lavanda.
- **Materiales:** arquitectura y calles pintadas a mano, con poco ruido. Robots lisos, con bandas blancas duras de brillo y
  líneas de panel finas, como metal pulido o plástico de calidad.
- **Reflejos:** el agua refleja la escena real (`WaterMirror`, solo cerca del agua y a baja resolución). Los vidrios, y el piso
  visto casi al ras, reflejan una panorámica fija (`sky/street.png`): tras cambios grandes en la ciudad se rehace con
  `tools/shot.sh res://tools/bake_street.gd -- bake` y una importación. Siempre suaves y en escalones, nunca espejos realistas.
- **Mundo:** barrio japonés futurista y cotidiano: canales, postes con cables, tiendas chicas, transporte elevado,
  anillos de duelo holográficos y neón cian/azul discreto. Hitos: faro con el Gran Reloj, teleférico, canal, puentes, santuario.
- **Interfaz:** vidrio oscuro translúcido, geométrico, con bordes finos cian o blancos y letra sans nítida. En juego, poco y en las
  esquinas. Menús con el modelo 3D grande, filtros con iconos y barras de datos breves. Ámbar para lo elegido.

Acentos: cian `5fe0e6`, ámbar `ffb83d`, vidrio `101c2b` al 80 %, texto `f2f8fb`, texto suave `9fb6c6`, peligro `ff6b57`, bien `63d98a`.
Toda ejecución de prueba usa `tools/godot.sh` o `tools/shot.sh`, que renderizan en un escritorio invisible y sin sonido.

## Arquitectura
`src/domain` reglas puras (RefCounted, sin nodos) · `src/application` casos de uso · `src/infrastructure`
archivos · `src/presentation` nodos. Las dependencias apuntan solo hacia el dominio. Contenido en `data/*.json`.

## Contratos entre módulos
Familias de piezas: `tsubame`, `kamado`, `hanabi`, `shirasagi`, `komainu`,
`kitsune`, `namazu`, `silente` (aspecto de cada una en la sección Karakuri).

`KarakuriModel` (Node3D, `src/presentation/actors/karakuri_model.gd`)
- `build(families: Dictionary, kokoro_color: Color)`; clave slot, valor familia. Altura aproximada 1.1 m.
- `play(anim: String)`: idle, walk, melee, ranged, guard, hit, wind, defeat, victory. Señal `anim_finished(anim)`.
- `set_broken(slot: String, broken: bool)` · `slot_position(slot: String) -> Vector3` (global).

`HumanModel` (Node3D, `src/presentation/actors/human_model.gd`)
- `build(look: Dictionary)`: `skin`, `hair_color`, `top_color`, `bottom_color`, `shoes_color` (hex);
  `hair` (corto, melena, coleta, rodete, puntas, rapado), `top` (haori, campera, delantal, uniforme),
  `hat` (ninguno, gorra, sombrero_paja, vincha), `accessory` (ninguno, bufanda, mochila, anteojos). Altura 1.6 m.
- `play(anim)`: idle, walk, run, talk, wave, cheer.
- `sit` y `perch` apoyan la cadera en la altura de `SEATS` y calculan las piernas según el cuerpo. El aspecto lleva `seated` para que
  abrigos y polleras no atraviesen el asiento. Lo revisa `playthrough -- seated`.
- `every`: cuadros entre poses; la gente lejana o fuera de cámara se anima con menos frecuencia.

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
- `MapScreen`: mapa (`UiCityMap`) con historias y lugares; elegir marca el destino, señal `travel(stop)` para el rickshaw.
- `UiPointers`: carteles sobre las personas: `main`, `side`, `locked`, `goal` (rombos) y `duel`, `shop`, `talk` (chicos). Fuera de
  cuadro, el que se sigue queda como flecha en el borde.
- `StreetGuide` (`explore/`): `path(from, to)`, camino a pie con A* en celdas de 2 m sobre `map_shapes()`.
- `DialogueBox.ask(text, options, kinds)`: una opción de historia va a color pleno, con icono y rótulo.
- `UiSettings.fit_detail()`: tope de 1,75 millones de puntos para el mundo 3D; textos y menús usan toda la resolución.

Destino: `GameSession.head_for(point)` fija `GameState.goal`; se borra al llegar o al seguir una historia.

`BattleScene` (Node3D, `src/presentation/battle/battle_scene.gd`): `start(rival_id: String, seed: int)`, señal `finished(report: Dictionary)`.

### Idiomas
Español (origen) e inglés. El texto en español es la clave; la traducción vive en `data/i18n/en_<modulo>.json`
(`{"texto en español": "English text"}`). Todo texto visible pasa por `tr("...")` o `I18n.text(...)` **antes** de
formatear con `%`, incluidos los datos (nombres, descripciones, diálogos) y lo dibujado en `_draw`.
Las pantallas se actualizan al cambiar el idioma. Los carteles de la ciudad son nombres propios y no cambian.

## Vara de calidad visual
Las imágenes de referencia del usuario fijan el **nivel de acabado**, nunca el contenido: robots, personajes, lugares,
carteles e interfaz son propios. Cada ronda se puntúa de 1 a 5 a la altura de los ojos y con la cámara de juego.

| Criterio | Meta | Hoy |
| --- | --- | --- |
| Contorno de tinta en edificios y objetos cercanos | líneas finas y parejas, también dentro de la forma | 4 |
| Materiales | juntas, ladrillo, revoque, desgaste y manchas suaves pintadas | 3,5 |
| Luz | degradés cálidos y fríos, oclusión en esquinas, reflejos en vidrio y agua | 4 |
| Densidad urbana | cables, cañerías, carteles, plantas y equipos en cada fachada | 4 |
| Vida en la calle | gente y robots variados a la vista desde cualquier punto | 3,5 |
| Profundidad | capas: primer plano, calle, torres lejanas, montes con bruma | 4,5 |
| Robots | planchas con volumen, brillo pintado, líneas de panel finas, siluetas con carácter | 4 |
| Personas | manos, ropa con pliegues, proporciones y poses naturales | 4 |

Se sigue puliendo hasta que ningún criterio baje de 4 y el juego sostenga 60 fps en la PC de desarrollo.
