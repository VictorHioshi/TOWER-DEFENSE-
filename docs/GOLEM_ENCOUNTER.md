# Corte jugable: Gólem Catedral

La base visual aprobada de Alise sigue intacta: las piernas del ciclo original, tiempos, altura de salto, dash, controles, armas y Crimson Burst no cambian. El primer encuentro añade decisiones al Gólem, no combos obligatorios ni otro sistema de combate.

- **Golpe de Catedral:** círculo amplio y brazos elevados. Respeta la anticipación de 0,80 s, el alcance horizontal de 155 px, 20 puntos de daño y 0,70 s de recuperación. Sal del círculo o esquiva con el dash que ya existe.
- **Embestida:** el Gólem se agacha y traza una franja con flechas que apunta a un lado. Se activa al bajar al 75 % de vida y si Alise mantiene distancia, con 0,88 s de aviso. Después sigue la ruta fijada, incluso si Alise cambió de lado, y solo puede golpear una vez por embestida. El salto, el dash y salir de la franja son contrajuegos; la retaguardia del punto de partida está fuera del ataque.
- **Abertura:** la luz verde menta del núcleo y el texto indican que dejó de atacar. No es un multiplicador de daño. Tras tumbar al Gólem, la victoria se muestra antes del reinicio original.

Las texturas del Gólem conservan sus dimensiones. Se detallaron bordes y grietas en sus cuatro piezas SVG. Las señales del suelo y la estela se dibujan con geometría 2D, sin nuevos atlas.

Para reproducir: aléjate después de quitarle aproximadamente un cuarto de vida. Espera las flechas, salta la franja y contraataca cuando aparezca «ABERTURA». Prueba también acercarte para verificar el golpe circular anterior.

La suite de Godot incluye las regresiones de movimiento, disparo, habilidad y efectos existentes, más secuencias de aviso, alcance, salto, esquiva, impacto único, recuperación y reinicio del nuevo ataque.

`golem_round_check.gd` completa una ronda real con los mismos botones que el jugador. Le enseña a la prueba a girar, disparar y saltar al ver el aviso, sin forzar vida, daño ni posición. En la comparación a 60 Hz, llegó a la victoria en 20,7 segundos, leyó la embestida y pasó por la recuperación.
