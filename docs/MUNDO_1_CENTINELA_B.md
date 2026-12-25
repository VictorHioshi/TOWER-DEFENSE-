# Mundo 1 · Centinela del Alba (variante B, #131)

Base: 852e5a4f9103e8152b082c526b840dd8c14baa2f de ia-de-mierda. Rama candidata: mundo-1-monstruos. Godot 4.4.1. Aprobación del usuario: B · #131, con alas.

Fuente: Knight_character_design_sheet_poses_7c2a3d3d.jpg, proporcionado por el usuario. SHA-256 a7299a9d5b7b627177a871d23b86f58e474468977a01371bda8fed75b1bf5587. La lámina original y los extras quedan en la copia organizada privada, no en el repositorio.
- Dos poses separadas por componentes de primer plano; transparencia y descontaminación del borde, sin redibujar ni crear poses. Se voltea el reposo para que ambos archivos miren a la izquierda. Ambos mantienen escala de píxel y lienzo 960×768, pivote (650,744) y altura del suelo común. Sin sombra incorporada.
- Render con Sprite2D y escala 0.18, filtro lineal y mipmaps: reposo al avanzar/advertir, estocada durante 0,28 s del impacto y regreso a reposo; espejo de la base cuando el enemigo cambia de orientación. No altera las mallas de los combatientes anteriores.
- Variante nueva 3, esbirro de 350 PV, exclusivamente una plaza duplicada de lancero en la segunda oleada 1-1; primera oleada intacta (así se conservan las pruebas de Alise y armas). Se mantienen los tipos previos y las 3 oleadas 5/6/9, 20 enemigos. Se preservan las etapas 1-2, 1-3 y 1-4.
- Bloqueo frontal: daño ×0,55 y destello; golpes por detrás, quemadura y recuperación no reducidos. Estocada: 0,86 s de aviso, 11 PV, alcance 108 px y 0,94 s de recuperación. Sin filo rúnico, sin ataque antes de aviso, sin daño repetido por fotograma. Se usa el alma LANCERO existente sin modificar Alise, sus kits o taxonomía.
- Scripts de captura/prueba: world_one_centinela_check.gd y tools/world_one_centinela_capture.gd; pruebas en campaña real. El script de extracción requiere únicamente el original y Pillow/NumPy/SciPy. La captura de combate aísla el actor solo en una fixture local, no en el juego final.
- No se modifica main, ni ia-de-mierda, ni mapas, menú, vestíbulo, Alise, sus poderes/fuego, lancero, grifo, acorazado, Capitán de Marfil, Grifo Alfa, Gólem del Sol.

## Validación final
- Importación final Godot 4.4.1 sin SCRIPT ERROR, Parse Error ni ERROR.
- 76/76 pasos locales de ejecución/exportación del workflow (74 scripts, arranque y exportación Web); importación + 76 = 77/77 verificaciones ejecutables. Comprobado WASM no vacío y botón fullscreen. No se activó GitHub Actions ni se desplegó Pages.
- 22/22 comprobaciones específicas del Centinela. Capturas reales en segunda oleada, bloqueo, aviso previo, impacto de 100 a 89 PV de Alise y estocada evadida con 100 PV. Algunas pruebas cierran con avisos de liberación de objetos, no errores de compilación/ejecución.
- Primera iteración ocupaba un lancero de la primera oleada y rompió 2 tests de habilidades que esperaban el franco original. Se trasladó a una plaza de la segunda oleada y se repitió la totalidad, sin tocar los tests previos ni Alise.
