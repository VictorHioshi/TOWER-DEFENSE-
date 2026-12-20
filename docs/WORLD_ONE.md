# Mundo I, ruta jugable

El juego abre en **1-1**. **Mapas / M** abre el selector de etapas sin cambiar el control de Alise. **Catedral de Drearia** sigue disponible como arena de prueba original.

| Etapa | Contenido |
| --- | --- |
| 1-1, Puerta del Alba | Patrulla de cinco esbirros (350 / 350 / 350 / 500 / 500 PV). El Lancero de Marfil presiona en tierra, el Grifo de Zafiro anuncia su picado, el cuarto esbirro añade una onda de viento y el Guardia Acorazado final protege el frente. Derrotar a la patrulla desbloquea la salida. |
| 1-2, Viaducto de las Cascadas | Ruta de plataformas con tres sellos y tres esbirros. |
| 1-3, Ruinas de los Guardianes | Ruta de plataformas con tres sellos y cuatro esbirros. |
| 1-4, Plaza del Sol | Ruta de plataformas con tres sellos y cuatro esbirros. |

Se utilizan los cuatro panoramas y las cuatro hojas de plataformas aportados. Los PNG de colisión visual son recortes con transparencia; las colisiones se colocan en Godot, no se toman del fondo. Los esbirros usan los conceptos aportados con animación procedural; aún no tienen hojas de fotogramas dibujadas. El jefe de 1-1 no forma parte de esta entrega. Los mapas 1-2 a 1-4 reutilizan las clases de esbirro disponibles, no a los jefes. Hasta dos esbirros pueden estar activos a la vez; sus avisos de ataque se escalonan. Los grifos patrullan en el aire, se comprometen al picado y quedan al alcance durante su recuperación. Los sellos y las patrullas desbloquean juntos la salida. El camino principal termina poco después de la última plataforma; los panoramas conservan sus proporciones y continúan detrás del piso, sin una placa negra. Cada mapa tiene 7 plataformas repartidas en tres grupos, con espacios de combate en el suelo entre ellos. Conservan sus huecos de caída y los mapas de travesía mantienen sus tres sellos.

El rifle de Alise usa una silueta provisional compacta y una pose ilustrada de dos manos. Las texturas activas de caminata, carrera y ataque de pistola conservan su resolución y transparencia, con un ajuste local de contraste para definir mejor sus detalles. Se conserva el fogonazo reciente, el retroceso por arma, los pies anclados y el mismo combate.

Mantén **Shift** y dispara con **Z** para apuntar hacia arriba en PC. En móvil, inclina el joystick hacia arriba y pulsa **Ataque**. Los disparos normales no buscan enemigos. La **Retícula** conserva su fijación como habilidad especial.

### Progreso y Burst

Abre **Progreso** (tecla **P** o botón junto a **Mapas**). Alise comienza como
Pistolero de nivel 1. En el Mundo I, cada esbirro vencido y cada salida de
mazmorra otorgan XP progresiva hasta nivel 200; la arena de práctica no da XP.
El guardado es local al navegador o dispositivo. La barra bajo sus pies refleja
su salud real y no se mueve al cambiar de pose.

Todas las clases parten de 10% de probabilidad crítica y +40% daño al hacer
crítico. En Alise, Burst da +20% físico, +30% mágico y reduce en 20% el daño
recibido (el Escudo se resuelve primero). Ascuas es magia; las balas, Retícula,
Ráfaga, Danza, Ejecución y Embestida son físicas para este sistema. Se redondea
una vez tras los modificadores. Un crítico en el número flotante lleva `!`.
El árbol permite mejorar ofensiva, puntería y defensa. Las demás clases tienen
perfiles de balance pero aún no son personajes jugables.
