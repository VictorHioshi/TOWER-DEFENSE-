# Age of Defenders: Demon Souls

Juego de acción lateral en **Godot 4.4.1** (GL Compatibility, web y móvil). Abre la carpeta en Godot y pulsa F5.

- **Mundo I:** etapas 1-1 a 1-4. Jefes: Coloso Rampante (1-2), Rey Demonio Menor (1-3) y Gólem del Sol (1-4).
- **Almas:** al rematar con Ejecución o con el combo, Alise guarda el alma del enemigo (máximo 3; cada tercera baja normal también deja una). La siguiente habilidad ofensiva la gasta y el enemigo ataca como espectro. Código: `alise_souls.gd`.
- **Cargador:** `alise_magazine.gd`. Pulsar ataque en la zona dorada hace la recarga perfecta (+25% de daño en ese cargador).
- **Burst:** se carga con 0,14 por punto de daño y termina con el Juicio, un rayo de 150 de daño base.
- **Enemigos nuevos:** tabla `SKINS` en `world_one_boss.gd`; el arte se prepara con `tools/build_demon_foes.py`.

La versión web anterior (Next.js) sigue en la rama `main`. Más detalles en `docs/`.
