# Alise: animaciones nuevas de Godot 4.4.1

## Cambios por archivo

| Archivo | Cambio |
| --- | --- |
| `assets/alise/<animación>/` | Una página de atlas RGBA por clip, con el JSON entregado y sidecar de importación Lossless con mipmaps. Los cels tienen 8 px de margen de atlas. Solo se exporta una resolución por clip; las tres variantes principales usan los atlas de mayor densidad descritos al final. |
| `assets/alise/alise_hd_sprite_frames.tres` | Recurso `SpriteFrames`: 9 animaciones, 8 cuadros por clip, FPS y bucles del JSON. Las poses independientes y muerte no repiten. |
| `training.tscn` | `HDVisual/Body` (`AnimatedSprite2D`), `HDVisual/Muzzle` (`Marker2D`). Escala editable en `HDVisual.alise_screen_scale` (escena: 0,395). |
| `alise_hd_visual.gd` | Árbitro visual `enum + match`, anclaje inferior centrado, `flip_h`, dos tiros alternados, poses transitorias centralizadas y reproducción visual de la muerte. |
| `rig.gd` | Los atlas anteriores no se retienen todos a la vez. Se mantiene el arte y composición especiales de agachado y Burst. |
| `alise_motor.gd` | Pasa a la vista el estado ya resuelto, el disparo aceptado y el impacto recibido. No cambia colisión, velocidad, controles, cadencia ni daño. |
| `training_shot.gd`, `combat_fx.gd` | El trazo y el fogonazo salen del cañón dibujado. El barrido lógico original se conserva: el desplazamiento del trazo se disipa durante los primeros 80 ms. Flash y números solo al confirmar daño, sin un segundo hitstop. La cámara conserva un solo controlador. |
| `alise_motion_fx.gd` | Reutiliza seis ecos, siete marcas y 52 elementos de polvo/brasas; sin instanciar por efecto. Los efectos existentes de habilidades siguen usando sus propios límites. |
| `alise_hd_integration_check.gd`, `.github/workflows/web.yml` | Prueba automática de los 72 cels, flips, saltos, disparo sin cambio de daño, dash/esquiva, buff, golpe y muerte. |

## Estados

| Estado | Animación | Condición visual |
| --- | --- | --- |
| Idle | `ataque_pistola`, cuadro 01 | En el suelo, sin movimiento ni acción; respiración ±1,5%, ciclo de 1,2 s, leve balanceo. |
| Correr | `correr` (bucle 14 FPS nominal) | En el suelo, velocidad lateral >19. La fase sigue la distancia; escala ×1,35; ajuste limitado del pie de apoyo. |
| Subida / punto alto / caída | `salto`, 01–02 / 03–04 / 05–06 | Velocidad vertical; umbral de ápice ±96 px/s. |
| Aterrizaje | `salto`, 07–08 | Contacto con el suelo, durante 90 ms, sin bloquear un nuevo salto. |
| Doble salto | `doble_salto` | Se consumió el segundo salto en el aire. |
| Dash | `dash` | Mientras dura el dash normal. Burst conserva su dash propio. |
| Esquiva | `esquiva` | Recuperación visual del dash terrestre sin dirección mantenida; no añade botón ni invulnerabilidad. |
| Ataque | `ataque_pistola` ⇄ `ataque_pistola_b` | Cada disparo aceptado. Cambia a locomoción/salto al entrar a recuperación. Cadencia intacta. |
| Golpe recibido | `salto`, cuadro 08 | Daño efectivamente recibido; flash blanco y retroceso solo del sprite. |
| Muerte | `muerte` | Proyección independiente en el punto de caída: cámara lenta visual breve, conserva último cuadro y desvanece. Respawn inmediato del demo intacto. |
| Habilidad | `habilidades_poses`, cel asignado | Al inicio de una habilidad en suelo y quieta; no corta locomoción, partículas, cut-in ni VFX. Retícula/Ejecución usan la anticipación ya existente; Recarga y Burst muestran la pose al activar. |
| Agachada o Burst activo | Arte existente | Conserva agacharse/disparar bajo y el arte, levitación, armas y dash de Burst. |

Las poses temporales de idle y golpe están en `PROVISIONAL`. La tabla del arma normal (coordenadas 0-based de la hoja media) está en `_muzzle_pixel`; el disparo A sale del cuadro 03, el B del 04 (en el 03 del B el cañón apunta en diagonal). No se añade una bala por cada dibujo: se conserva la cantidad de disparos del arma.

## Pruebas

1. Abre la raíz en Godot **4.4.1**, espera la importación y ejecuta `training.tscn` (F6) o el proyecto (F5).
2. En PC, usa **flechas/A-D** para ir y volver; comprueba que los pies mantienen el mismo pivote al girar y pasar de idle a carrera. **Espacio** una y dos veces, **K** para dash; suelta dirección al final para ver la recuperación de esquiva. Comprueba también **S** para agacharse y **Q** para cambiar de arma.
3. **J** para disparar dos veces y ver ambas poses; prueba mover/saltar durante recuperación. Conecta contra el Gólem para comprobar daño, flash y número; no aparece impacto al fallar. Usa los iconos laterales para las habilidades y **B** para Burst cuando tenga carga.
4. En Android, pon el juego en horizontal y toca **Pantalla completa**. Repite las pruebas con joystick y botones. Para medición real en un dispositivo medio, abre una compilación de depuración con el monitor remoto y anota FPS, memoria de texturas y draw calls en idle, dash y mayor carga (Retícula/Burst).
5. Smoke: `godot --headless --editor --import --path . --quit` y luego `godot --headless --fixed-fps 60 --path . --script res://alise_hd_integration_check.gd`.

Alta retiene el doble de resolución por eje donde se suministró; media usa aproximadamente un cuarto de los píxeles por cel. Se eligió un perfil mixto para móvil. Salto y muerte solo se recibieron en media. Se mantuvo GL Compatibility y `canvas_items`; el pack usa Linear con mipmaps. El proyecto base no tenía MSAA 2D activo. No se activa globalmente ni se usa ASTC en la exportación web sin validar la GPU, para no agrandar costes o introducir incompatibilidad.

### Medición local de la primera versión (100% hojas media)

Compatibility (OpenGL por software), ventana 1280×576: 128,0 MB de texturas en reposo, 128,3 MB durante el dash, 128,2 MB durante Retícula y 132,5 MB durante muerte. Antes de cargar el arte anterior bajo demanda, el reposo marcaba 197,3 MB. Se observaron 214 / 234 / 307 / 241 llamadas de dibujo respectivamente. Son lecturas puntuales del motor en escritorio; no equivalen a un perfil de Android ni a FPS medidos en un teléfono.

## Ajuste visual posterior: nitidez y lectura de la acción

La comparación en el mismo encuadre confirmó que el arte nuevo al 50% se veía más suave. Reposo provisional, carrera y ambos ataques usan ahora atlas derivados de los PNG originales a aproximadamente 75% de tamaño por eje, sin incluir sus copias al 50%. Los otros seis clips conservan la resolución media. Se mantuvieron el filtro lineal, los mipmaps y la compresión Lossless.

En la escena, el tamaño de Alise pasa de 0,35 a 0,395 (13% más a escala visual; el valor predeterminado del script sigue en 0,35). El cambio de densidad afecta solo al dibujo. Conserva el pivote, la escala relativa, el reflejo del cañón y las mismas colisiones. La sombra de contacto se atenúa al saltar. Se separaron los planos con vitrales fríos y cálidos para dejar a Alise y sus efectos por delante del fondo.

Medición local OpenGL por software, 1280×576: 142,0 MB de texturas en reposo/carrera, 142,3 MB en dash y 142,6 MB durante Burst (sin FPS de teléfono). Las capturas en el mismo encuadre verifican que el nuevo atlas no cambia el apoyo inferior ni el origen visible de los disparos.

## Recuperación de la locomoción original dentro de la versión HD

El perfil activo usa el compositor original para caminar, correr, saltar, hacer dash y disparar en movimiento. Las poses HD fijas no pueden tapar los pies cuando hay entrada direccional o movimiento efectivo. La carrera vuelve a tener los 12 cels gobernados por distancia y los apoyos de la versión anterior. El dash muestra estelas con la misma pose original que está dibujando.

Los atlas principales de movimiento están residentes antes de empezar a jugar para evitar decodificarlos al alternar carrera/disparo o al saltar. El recurso HD completo sigue en el proyecto; el perfil activo no carga carrera, dash y doble salto del pack simultáneamente. Mantiene las poses nuevas en reposo, disparo quieto, habilidades, golpe en reposo y muerte, y la iluminación de la catedral.

La reproducción fija de 236 cuadros comparó posición, velocidad, fase de carrera, cel seleccionado, estado aéreo, disparos y dash contra la versión anterior `99f7aeb`: coincide. La prueba de disparar moviéndose verifica tanto el apoyo del pie como que el compositor de piernas sea **visible**, no solo que calcule colores y poses detrás de otro sprite.

La prueba OpenGL 1280×576 midió ~172 MB de texturas residentes con el perfil activo (escenas de reposo, carrera, disparo móvil, salto y dash). Para recortar memoria sin cambiar cels, conviene empaquetar en atlas recortados las poses antiguas de movimiento manteniendo anclas/offsets. No se usó compresión de VRAM que degradara sus bordes ni se midieron FPS de un teléfono físico.
