# Láminas de combate de Alise

La física, hitboxes, alcance, relojes, daño, guardado y controles siguen en sus scripts originales. Los atlas transparentes recortan los cels de las tres referencias sin exportar las láminas completas.

- **Golpe recibido:** cuatro cels en una reacción exclusivamente visual de 200 ms (impacto, retroceso, estabilización, recuperación). El destello solo sigue un impacto aceptado. Marcha y control aéreo tienen prioridad sobre la pose estática para que la reacción no corte la movilidad.
- **Dash normal:** seis cels durante los 180 ms previamente existentes, con ancla calibrada por cel, reflejo y ecos del mismo atlas. El arco carmesí es un efecto transitorio del pool, no está pegado a cada eco. Burst y su desplazamiento flotante conservan su clip propio.
- **Habilidades:** cada par de cels pertenece a una habilidad, no a una misma animación de ocho pasos. Ejecución cambia al golpe, Recarga pasa de arma alzada a liberación, Retícula pulsa con sus disparos reales y Encarnación muestra preparación e ignición antes del vuelo. Correr, saltar y disparar siguen respondiendo. Los efectos procedurales de ceniza, brasa, marca e ignición reutilizan los sistemas y pools existentes.

Verificaciones: `alise_reference_poses_check.gd`, `alise_dash_size_check.gd`, `alise_hd_integration_check.gd`, `alise_cast_pose_check.gd`, `crimson_art_check.gd`. En PC: Entrenamiento ofrece todos los poderes sin modificar el guardado; prueba Espacio para dash, 1/3/5 para Retícula/Recarga/Ejecución y B con Burst cargado.
