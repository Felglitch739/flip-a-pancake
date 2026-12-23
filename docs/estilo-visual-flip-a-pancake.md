# Estilo visual — Flip a Pancake

**Decisión recomendada: liso low-poly (rounded low-poly).**
No blocky puro, no voxel. El chef de la imagen de comparación lo deja claro: el de la derecha se ve tierno y se antoja; los otros dos se ven como "otro juego de Roblox".

Imagen: `estilos-comparacion-chef.webp` (mismo chef en los 3 estilos).

## Primero, qué es cada uno (no son lo mismo)

- **Blocky:** formas de caja, esquinas duras, proporciones simples. El Roblox clásico (R6). Se construye con Parts en Studio, casi sin Blender.
- **Voxel:** todo construido con cubitos visibles, bordes escalonados, lenguaje de cuadrícula. Estilo Minecraft.
- **Low-poly liso:** geometría simplificada pero con formas redondeadas y planos suaves. Un personaje redondo puede ser low-poly; un blocky también puede ser low-poly. Low-poly describe *cuántos* polígonos, no la forma. El estilo que se recomienda aquí es low-poly **liso/redondeado**.

## Comparación para Flip a Pancake

| | Blocky | Voxel | Liso low-poly ✅ |
|---|---|---|---|
| **Vibe** | Roblox clásico, nostálgico, "2010" | Minecraft, apilable, cuadriculado | Tierno, moderno, tipo Adopt Me / Pet Simulator / Pull a Potato |
| **La comida ¿se antoja?** | No mucho: el pancake es un disco plano | Poco: el pancake se ve escalonado, como galleta | Sí: dorado, brillo de miel, formas suaves |
| **12 critters distinguibles** | Difícil: todos son cajas con otra cara | Difícil: todos son cubos, se confunden | Mejor: silueta, color y accesorio distinguen a cada uno |
| **Thumbnail** | Se pierde entre miles de juegos blocky | Llama la atención, pero se ve "de cubos" | El que mejor se lee en chiquito y el que más vende el juego |
| **Velocidad de hacer** | La más rápida: Parts en Studio | Media: exige disciplina de cuadrícula constante | Media: Blender con formas simples, reutilizables |
| **Rendimiento en celular** | Excelente | Bueno, pero muchos cubitos pequeños se vuelven densos | Excelente: es el estilo de los simuladores justo por eso, sobrevive en un Android gama media |
| **Animación / juice** | Rígido, el flip se ve tieso | El flip escalonado se ve raro | El flip, el squash & stretch y las partículas se ven naturales |
| **Riesgo para ustedes** | Se ve genérico, nada propio | Si un modelo rompe la cuadrícula, se nota muchísimo | Si un modelo se pasa de detalle, se nota; la regla lo evita |

## Por qué liso low-poly gana para ESTE juego

1. **El público son niños y la comida manda.** Un simulador de cocina vive o muere por verse apetitoso. El pancake dorado con miel brillando solo funciona en formas suaves.
2. **Los critters son el producto.** Como en los juegos que investigamos, el presupuesto de pulido va al coleccionable. 12 critters + 1 secreto necesitan siluetas legibles a tamaño de juego y en miniatura. En blocky/voxel, la rareza solo se distingue por color; en liso, por forma + color + tamaño.
3. **Es el carril de los simuladores.** Low/mid-poly es "the simulator workhorse: clean topology, simple textures. Tycoons, pet simulators, anything with a lot of objects on screen" — y sobrevive en celular porque los meshes esculpidos con PBR cuestan el doble: una vez al hacerlo y otra en cada frame.
4. **Es el más amable con su punto débil.** Con Codex nunca lograron buen modelado, VFX/SFX ni game feel. Las formas redondeadas simples (esfera achatada, cilindro, cono suave) son lo más fácil de lograr en Blender y con IA; el voxel exige una cuadrícula perfecta en cada modelo y el realista exige esculpir + retopología + bake, tres pasadas.
5. **La torre de pancakes es el chiste visual.** Una torre apilada de discos suaves con miel chorreando se lee al instante. En voxel, la torre es una escalera de cubos.

## Lo que NO cambia

- **El avatar del jugador sigue siendo el de Roblox (R6/R15).** No peleen con la plataforma: el jugador es blocky por defecto, y eso está bien. El estilo liso va en el mundo, los plots, las cocinas, los critters y los pancakes.
- **Los plots/base se construyen modulares**, no como un solo mesh gigante: un muro, un pilar, una mesa, una estufa. Un solo mesh enorme rompe el occlusion culling y obliga a renderizar todo siempre.

## Reglas del estilo (para que Leo y tú no se desfasen)

1. **Proporciones chibi:** cabeza grande (~1/3 del cuerpo), cuerpo corto, brazos/piernas cortos. Ojos grandes, mismo estilo de ojos en los 13 critters.
2. **Paleta cálida de desayuno:** dorado pancake `#E8A94C`, miel/ámbar `#D97A1F`, mantequilla `#F7D774`, fresa `#FF7A9E`, menta `#7ED9A0`, crema `#FFF3DC`. Fondos claros, no oscuros.
3. **Sombreado simple:** colores planos + una sombra suave. Sin PBR, sin texturas realistas, sin normal maps en critters.
4. **Sin contorno negro grueso en todo** o con contorno en todo: elijan una y no la mezclen. Recomendado: sin contorno, con sombra suave.
5. **Presupuestos (rangos estándar verificados):** critters con rig 1,500–4,500 triángulos (~2,000 común, ~3,500 un Titan); props héroe 400–1,500; props repetidos 50–300; límite duro de Roblox: 20,000 triángulos por MeshPart (más que eso no importa). Colisión en `Box`/`Hull`, nunca `Precise` en props.
6. **Prueba del thumbnail:** achiquen el critter al tamaño de la lista del juego. Si no se distingue cabeza, cuerpo y accesorio, la silueta está mal; más detalle no lo arregla.
7. **Un critter primero, no los 12.** Modelen UNO en liso low-poly (el Golden Syrup Titan o el critter base), lo prueban en Studio, en celular y en thumbnail. Si pasa, ese es el template para los otros 12. Esto es la misma regla anti-spaghetti del proyecto: un módulo a la vez.

## Lo que falta decidir (no lo decido yo)

- ¿Ojos estilo Adopt Me (grandes, brillantes) o estilo simple (dos puntos + sonrisa)? Elijan con el critter de prueba.
- ¿La cocina/plot es cocina casera cálida o cocina de restaurante? Eso define los props, no el estilo de los critters.

## Fuentes

- Bevel, "Choosing an art style for your Roblox game" — los 4 carriles, low/mid-poly como workhorse de simuladores, costo 4x de realista vs stud, costo en cada frame en móvil: https://bevel.team/blog/choosing-an-art-style-for-your-roblox-game
- Tripo3D, "Roblox Low Poly Style: Blocky and Voxel Models Explained" — low-poly ≠ blocky ≠ voxel; prueba de silueta/thumbnail: https://www.tripo3d.ai/blog/roblox-low-poly-style-blocky-and-voxel-models-explained
- Roblox asset optimization workflow — workflow modular, no un solo mesh gigante: https://github.com/rayluxembourg/roblox-skills/blob/HEAD/docs/ROBLOX-ASSET-OPTIMIZATION-WORKFLOW.md
- Límite de 20,000 tris por MeshPart y presupuestos por tipo de asset: investigación profunda de Roblox para Flip a Pancake, 23 dic 2026 (`workspace/research_notes/roblox-art-styles-flip-a-pancake-20261223-1907/report.md`).
