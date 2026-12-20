# Lectura del combate en Drearia

- **Encuadre del doble salto.** Cerca de un Gólem vivo, la cámara calcula el encuadre vertical con la parte alta de Alise y espacio para el piso de la arena. Esto sigue funcionando en la apertura del jefe, no solo durante un aviso. Vuelve suavemente al encuadre terrestre; no modifica la altura, el salto ni el temblor.
- **Avisos durante Encarnación Carmesí.** Si el Gólem anuncia golpe o embestida, su misma figura de peligro se dibuja por encima del retrato y por debajo de los controles. El contraste adicional no ensancha el área real de daño. Se retira al salir de la anticipación y no altera el tiempo del retrato ni la entrada.
- **Retícula.** Los tres impactos ligeros se leen por separado, y el remate conserva su número dorado, flash completo y onda de choque. El total de una ráfaga acertada sigue siendo 36 (7 + 7 + 7 + 15); los fallos no muestran daño.

Para verificar en la arena: carga el Burst disparando al Gólem, actívalo cerca de un aviso de ataque y salta dos veces durante una apertura. Comprueba que se siguen viendo Alise, el Gólem y el sitio donde aterrizar. Activa Retícula frente al Gólem para comparar sus tres impactos ligeros con el remate.

## Salto y respuesta del ataque

- Solo se redujo el impulso del segundo salto (de 490 a 402 unidades/s). El primer salto conserva su impulso y altura, y los dos conservan el avance horizontal y las colisiones.
- Para comparar las armas con el mismo enemigo, cambia con **Q** y dispara con **J** sin moverte y luego en carrera. Pistolas, rifle y Magnum tienen una recuperación visual distinta; no cambia la cadencia ni la trayectoria de sus proyectiles.
- El retrato de Encarnación conserva su duración y el control sigue activo. Antes de encenderse reúne brasas; la ignición abre un destello dorado y un pulso carmesí. Los avisos del Gólem quedan delante de estos efectos.

## Carrera, selección de arma y teclado

- La carrera en suelo pasa de 390 a 356 unidades/s a fondo. La caminata proporcional no cambia. El impulso y el control aéreo del salto y el dash mantienen sus valores originales.
- **PC:** ←/→ desplazan, ↑ salta, **Espacio** hace dash, **Z** dispara (también se puede mantener), **A** cambia de arma y **B** activa Burst con la barra cargada. Los controles táctiles conservan sus acciones.
- Rifle y Magnum tienen siluetas provisionales en la mano, con anclas por cuadro de la animación y espejo al girar. Las pistolas mantienen su arte. No son las armas definitivas de Flow; las poses especiales sin arma y la galería de cañones flotantes conservan el arte original.

## Reacción del disparo en reposo

Sobre los cuadros de tiro ya existentes, una malla deformable mueve el pecho y el antebrazo al disparar sin desplazar botas, colisión ni cámara. Las pistolas conservan sus dos poses, el rifle repite la postura con un retroceso corto visible en cada ronda y el Magnum tiene la reacción más marcada. La silueta del arma, el fogonazo y el arranque visual del proyectil comparten el anclaje deformado; la línea de daño permanece donde estaba. La malla se apaga al dejar el reposo y no altera la animación de carrera ni Burst.

El rifle normal usa un fogonazo corto ámbar, una pequeña bocanada y una estela breve que acompaña al proyectil, no una línea luminosa sostenida desde el arma. El disparo en reposo y en carrera usa la misma apariencia; se conservan los efectos especiales de Burst y Recarga Infernal.
