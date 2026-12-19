# Fuego aéreo de Encarnación Carmesí
- Las celdas de salto, doble salto y ataque aéreo conservan la paleta de Burst. La máscara sigue las mechas y el borde trasero de la capa sin teñir cara y armadura.
- Tres cintas curvas nacen detrás del personaje, se inclinan con la velocidad vertical y siguen su orientación visual. El fuego no se apaga en el punto alto ni se reinicia con el segundo impulso. El aro de suelo no sube con ella; vuelve suavemente al aterrizar.
- No cambia la duración de Burst, la altura de los saltos, el ciclo de marcha, las armas, el daño ni los controles. No se añade ninguna textura. Seguimos usando el mismo presupuesto de brasas; las cintas salen en una sola llamada de dibujo.
- `burst_air_flame_check.gd` cubre ambos sentidos, despegue, apogeo, caída, segundo impulso, disparo, aterrizaje y expiración real en el aire.
