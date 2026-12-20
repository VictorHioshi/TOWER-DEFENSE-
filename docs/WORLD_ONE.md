# Mundo I, ruta jugable

El juego abre en **1-1**. **Mapas / M** abre el selector de etapas sin cambiar el control de Alise. **Catedral de Drearia** sigue disponible como arena de prueba original.

| Etapa | Contenido |
| --- | --- |
| 1-1, Puerta del Alba | Tres oleadas: 5 esbirros, 6 esbirros, y 8 esbirros más un especial acorazado. Cada oleada sale tras derrotar a la anterior. La puerta se abre solo después de los 20. |
| 1-2, Viaducto de las Cascadas | Ruta de plataformas con tres sellos y tres esbirros. |
| 1-3, Ruinas de los Guardianes | Ruta de plataformas con tres sellos y cuatro esbirros. |
| 1-4, Plaza del Sol | Ruta de plataformas con tres sellos y cuatro esbirros. |

Se utilizan los cuatro panoramas y las cuatro hojas de plataformas aportados. Los PNG de colisión visual son recortes con transparencia; las colisiones se colocan en Godot, no se toman del fondo. Los esbirros usan los conceptos aportados con animación procedural; aún no tienen hojas de fotogramas dibujadas. El jefe de 1-1 no forma parte de esta entrega. Los mapas 1-2 a 1-4 reutilizan las clases de esbirro disponibles, no a los jefes. Las rutas 1-2 a 1-4 mantienen hasta dos esbirros activos a la vez; en 1-1 entra la oleada completa. Los avisos de ataque siguen escalonados. Los grifos patrullan en el aire, se comprometen al picado y quedan al alcance durante su recuperación. Los sellos y las patrullas desbloquean juntos la salida. La cámara de travesía conserva el piso al encuadrar saltos sin un rival cerca, también al completar la etapa. Puerta del Alba es aproximadamente 18% más corta; su salida y sus plataformas conservan el recorrido. El encuadre se recorta en los límites laterales reales, sin pilares ni tramos visibles fuera de la ruta. Las colisiones y el ancho jugable no se modifican. El camino principal termina poco después de la última plataforma; los panoramas conservan sus proporciones y continúan detrás del piso, sin una placa negra. Cada mapa tiene 7 plataformas repartidas en tres grupos, con espacios de combate en el suelo entre ellos. Conservan sus huecos de caída y los mapas de travesía mantienen sus tres sellos.

El rifle de Alise usa una silueta provisional compacta y una pose ilustrada de dos manos. Las texturas activas de caminata, carrera y ataque de pistola conservan su resolución y transparencia, con un ajuste local de contraste para definir mejor sus detalles. Se conserva el fogonazo reciente, el retroceso por arma, los pies anclados y el mismo combate.

Mantén **Shift** y dispara con **Z** para apuntar hacia arriba en PC. En móvil, inclina el joystick hacia arriba y pulsa **Ataque**. Los disparos normales no buscan enemigos. La **Retícula** conserva su fijación; al pulsar su botón, si no hay un rival válido delante, puede fijar uno cercano a la espalda sin mover a Alise. **Ascuas** señala también la altura de un grifo susceptible de impacto. Si pulsas una habilidad durante la pausa breve de un golpe, el juego guarda una pulsación un instante; no salta los tiempos de recarga.

Para bajar por **una sola plataforma**, mantén **↓** y pulsa **↑** en PC, o baja el **joystick** y toca **Salto** en móvil. La siguiente plataforma o el suelo siguen deteniendo la caída.

### Progreso y Burst

Abre **Progreso** (tecla **P** o botón junto a **Mapas**). Alise comienza como
Pistolero de nivel 1. En el Mundo I, cada esbirro vencido y cada salida de
mazmorra otorgan XP progresiva hasta nivel 200; la arena de práctica no da XP.
La barra de **XP** queda visible bajo el estado de la etapa. El guardado es local al navegador o dispositivo. La barra bajo sus pies refleja
su salud real y no se mueve al cambiar de pose.

Todas las clases parten de 10% de probabilidad crítica y +40% daño al hacer
crítico. En Alise, Burst da +20% físico, +30% mágico y reduce en 20% el daño
recibido (el Escudo se resuelve primero). Ascuas y el fuego de los cañones flotantes (apoyo y Ráfaga) usan el
bono mágico; las balas de mano, Retícula, Danza, Ejecución y Embestida son físicas.
Se redondea una vez tras los modificadores. Un crítico en el número flotante lleva `!`.
Dos proyectiles de apoyo salen por cada disparo normal aceptado en Burst y
siguen su apunte horizontal o elevado sin perseguir objetivos. Cada impacto
quita 4 PV de fuego sin crítico ni guardia con las estadísticas iniciales (3 base,
+30% mágico); el número naranja reúne impactos rápidos en el mismo enemigo.
Ráfaga lanza dos disparos de 34 base (44 de fuego por impacto en Burst sin
crítico ni guardia). Este daño directo se suma a la quemadura del campo.
Al activar Crimson Burst, los enemigos vivos de la arena en ese momento
arden durante 9 s. Cada segundo pierden el equivalente al 1,5% de sus PV
máximos, redondeado de forma acumulativa. La quemadura alcanza a los grifos
y a enemigos fuera de cámara, no depende de crítico ni de guardia frontal
y no se hereda a la siguiente oleada.

El árbol permite mejorar ofensiva, puntería y defensa. Las demás clases tienen
perfiles de balance pero aún no son personajes jugables.

### Continuidad de combate y final

- El aire limita la velocidad horizontal a 256 px/s y frena al soltar
  dirección, sin cambiar altura, doble salto, impulso del dash ni velocidad de suelo.
- Abre un **enlace** al acertar con pistolas desde el suelo. Acierta al mismo
  enemigo durante el salto y remata con Magnum. El remate añade un 32% al daño
  del disparo antes de aplicar la defensa del objetivo. El HUD indica el paso
  siguiente; las balas de apoyo, la quemadura y los fallos no suman pasos.
- Ráfaga busca un punto alcanzable al momento de lanzar: los dos disparos
  mejorados parten de sus bocas y pueden fallar si el objetivo esquiva.
  Embestida tiene un barrido de varias posiciones y toca una sola vez a cada
  enemigo, incluso en el aire si está dentro de la pasada.
- El Lancero reacciona a Alise agachada o acercándose con un barrido. El
  Acorazado elige un golpe frontal a corta distancia y se abre al recuperar.
  El Grifo decide entre picado y ráfaga en función de la cercanía. Sus mallas
  animan patas, brazos, alas, cola y armas según la acción, conservando el arte.
- La Plaza del Sol (1-4) termina con el Gólem del Sol: rompe su primera
  coraza y aprende a esquivar la segunda fase antes de aprovechar su abertura.
  Tras la victoria se guarda una elección permanente: **Fuego del Sol** aumenta
  el bono de magia durante Burst en 20 puntos porcentuales; **Escudo del Sol**
  bloquea dos golpes y dura 1,8 s más.
