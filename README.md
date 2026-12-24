# Age of Defenders: Demon Souls

Juego de acción lateral en **Godot 4.4.1** (GL Compatibility, web y móvil). Abre la carpeta en Godot y pulsa F5.

- **Mundo I:** etapas 1-1 a 1-4. Jefes: Capitán de Marfil (1-2), Grifo Alfa (1-3) y Gólem del Sol (1-4).
- **Almas:** al rematar con Ejecución o con el combo, Alise guarda el alma del enemigo (máximo 3; cada tercera baja normal también deja una). La siguiente habilidad ofensiva la gasta y el enemigo ataca como espectro. Código: `alise_souls.gd`.
- **Cargador:** `alise_magazine.gd`. Pulsar ataque en la zona dorada hace la recarga perfecta (+25% de daño en ese cargador).
- **Burst:** se carga con 0,14 por punto de daño y termina con el Juicio, un rayo de 150 de daño base.
- **Efectos de los poderes:** `alise_power_fx.gd` + `assets/powers/power.gdshader` (fuego, rayos, sellos, meteoros, escudo y balas). En campaña, `might` multiplica el daño y los poderes lanzan a los enemigos (`toss`).
- **Arte de Alise:** restaurado con `tools/repair_pistol_hair.py` y `tools/restore_alise_art.py` (modelo Real-ESRGAN anime, BSD-3).
- **Enemigos:** lancero, guardia acorazado y grifo (`world_one_boss.gd`); los jefes de 1-2 y 1-3 son versiones mayores de los mismos.

`ia-de-mierda` es la rama principal de trabajo. `main` conserva la beta web (Next.js), ya sin uso. Más detalles en `docs/`.
