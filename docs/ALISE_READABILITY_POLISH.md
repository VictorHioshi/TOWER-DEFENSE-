# Pulido de lectura: Alise y Burst

- **Movimiento:** el ritmo del motor, las transiciones a salto/dash y el patrón de carrera de 12 cels se conservan. La anticipación y el asentamiento son visuales; hombros, pelo y capa no frenan el personaje ni desplazan sus botas. El compositor de disparo en movimiento sigue por delante de las poses fijas.
- **Burst:** mantiene los 9 segundos, el retrato a pantalla completa, las tres siluetas de arma y sus disparos. La entrada concentra el brillo; el retrato deja ver el suelo y se vuelve más transparente si el Gólem está anunciando un ataque. No pausa el árbol ni intercepta entradas. Las armas flotantes conservan sus bocas y trayectorias cuando reaccionan a una emisión real; la segunda se asienta con un ritmo distinto. Ráfaga mantiene los dos proyectiles originales.
- **Lectura de efectos:** línea fina de Retícula, Recarga en torno a las armas, estela amplia y breve de Embestida. Se atenúa el humo decorativo que coincide con el aviso del Gólem; no se ocultan impactos, números, proyectiles ni las flechas de peligro.

Prueba recomendada: arranca y suelta el joystick, gira y dispara corriendo; luego activa Burst cuando veas el círculo o las flechas en el suelo. Debes poder seguir leyendo el aviso mientras salen el retrato y los fogonazos.

## Tamaño coherente y disparo normal más estable

La escena tenía un ajuste HD que producía ~106 px de altura visible en reposo frente a ~93 px al caminar. La calibración contra la bota deja los estados de reposo, caminata, apoyo de carrera y ambos disparos de pie cerca de 93–94 px lógicos. Solo se ajustan las poses de pie indicadas; ni el dash ni los cuadros aéreos se estiran para perseguir una caja de píxeles. Una corrección local de coronilla/hombro suaviza la diferencia del arte de caminata frente al de carrera, con zona muerta visual cerca del cambio de paso.

Los disparos de pie alternan dos extensiones erguidas, con pies centrados y alturas equivalentes. No saltan a la zancada baja del atlas alterno durante la recuperación. La boca sigue el cel de arma usado; el barrido y la cadencia originales no se cambian. El retroceso normal de los cels articulados queda en el antebrazo y el arma, no en cabeza/pelvis/pies. No hay sacudida de cámara por disparar al vacío; se conservan la respuesta por impacto confirmado y los efectos especiales.

La prueba de proporciones mide el alfa de los atlas con la escala de la escena final, comprueba el disparo a ambos lados y verifica que disparar al vacío no desplaza la cámara. Dos repeticiones de 236 cuadros tuvieron idénticas posiciones y velocidades, cadencia de los disparos, estado físico, salto y dash.
