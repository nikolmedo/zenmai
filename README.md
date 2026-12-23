# Karakuri: Corazón de Cuerda

Juego original de mundo abierto en 3D, con robots artesanales por piezas y duelos tácticos por turnos.
Hecho con Godot 4.8. En **Shiokaze**, ciudad de canales junto al mar, el Gran Reloj lleva diez años detenido
a las 11:11. Armá tu karakuri, elegí el carácter de su kokoro y ganá la Copa Marea Alta para darle cuerda.

## Controles

| Acción | Teclado y mouse | Joystick |
| --- | --- | --- |
| Moverse / cámara | WASD o flechas / mouse | Stick izquierdo / derecho |
| Correr / saltar | Shift / Espacio | Stick izquierdo o gatillo izquierdo / X |
| Hablar, desafiar, confirmar | E, Enter | A |
| Volver | Esc | B |
| Banco de trabajo / misiones | T / J | Y / Back |
| Mapa de la ciudad | M | Cruz ↑ |
| Ficha técnica (dentro del banco) | T | Y |
| Cambiar pestaña | Q / E | LB / RB |
| Pausa y guardado | Esc | Start |

Se puede guardar en cualquier momento de la exploración desde la pausa (3 ranuras). Tras el primer duelo el juego
pregunta si querés guardado automático; con él activo guarda después de cada duelo y de cada paso de misión, y un
engranaje abajo a la derecha avisa cuándo guarda y cuándo terminó. Se cambia en Pausa, Opciones. Durante un duelo no se guarda.

En el mapa se ven las historias y los lugares. Al elegir uno, el camino queda marcado en el minimapa y una flecha en pantalla indica hacia dónde ir.
El rombo con `!` señala a quien hace avanzar la historia: ámbar para la principal, cian para las secundarias.

En pantallas grandes el mundo se dibuja con menos puntos para mantener la fluidez. Se cambia en Pausa, Opciones, Imagen.

## Desarrollo

Requiere Godot 4.8 en `.tools/godot/`, o la variable `GODOT` apuntando al ejecutable.

```bash
tools/godot.sh --path .            # jugar (con HIDE=1 corre en un escritorio invisible)
tools/test.sh                      # todos los tests, en paralelo
tools/test.sh battle session       # solo esas suites
tools/shot.sh res://tools/playthrough.gd -- walk   # el juego se recorre solo y guarda capturas
tools/export.sh                    # ejecutables de Windows (x64 y ARM64) en build/
```

Diseño, historia y arquitectura: [docs/DESIGN.md](docs/DESIGN.md).

## Plataformas

- **Windows** x64 y ARM64: objetivo principal.
- **macOS**: preset incluido. Para distribuirlo hace falta firmarlo y notarizarlo desde una cuenta de Apple.
- **Android**: el render móvil y los tamaños táctiles ya están previstos. Faltan controles táctiles y el SDK.
