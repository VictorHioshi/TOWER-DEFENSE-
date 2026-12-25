# Arquera de Bruma · Mundo 1-2

Fuente privada #143 (Faceless_archer_holding_ornate_bow_78a999ce.jpg, SHA-256 98358149d6171f13f905b43247aa2fdbdeca19c9628db9363d4b1fe1699370a3). Las dos poses originales se separaron por componentes del fondo verde, sin redibujar; lienzo RGBA 1000×768, pivote (450,744), misma escala 0,17. La pose de descarga mira a la izquierda; la frontal se espeja únicamente al cambiar de dirección en partido.

- Una arquera de 145 HP en el tercer encuentro de 1-2; los otros dos patrulleros y el Capitán de Marfil permanecen.
- Mantiene distancia, retrocede si Alise se acerca a menos de 155 px, y se aproxima si supera 290 px; respeta límites de la pista.
- Flecha de 9 HP: aviso de 0,72 s, dirección bloqueada, 390 px de alcance, 430 px/s, contacto barrido con la cápsula real. Salto/esquiva permiten evitarla. No hereda escudo ni filo rúnico.
- Pose de ataque al liberar la flecha, reposo para desplazamiento y recuperación. Mipmaps y un único sprite.
- Prueba directa: 17 comprobaciones en escena real. Capturas reproducibles con tools/world_one_arquera_capture.gd; vida 100→91, evasión 100/100.
- Comprobaciones previas de Centinela y Pantera adaptadas únicamente para expresar que esos dos enemigos no aparecen fuera de 1-1 (un ID nuevo válido en 1-2 ya no se considera regresión). Las pruebas preexistentes de la rama de origen quedan intactas.
- Sin cambios a Alise, su fuego, menú, mapas, jefe anterior, rama ia-de-mierda ni main.
