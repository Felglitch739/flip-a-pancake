# Revisión de Flip a Pancake desde el repo

Rama `felix/progression-plot` · muestra SkyShowcase · 25 de diciembre de 2026

El jugador levanta la sartén, acierta el tiro en una barra de tiempo y sigue el pancake mientras cambia de forma. La Fuerza y el timing determinan la altura en un cielo compartido. Los distritos públicos pueden sumar impulso. Los critters se coleccionan y se pueden colocar en la torre para generar Syrup.

## Primero mira una partida corta

[Video de escritorio](../refs/SkyShowcase.mp4) · [Video de iPhone 7 simulado](../refs/SkyShowcase-mobile.mp4) · [Comparación anterior sin HUD del juego](../refs/SkyMorph-Comparacion.jpg)

Los dos videos están sin audio. Si el visor de GitHub solo ofrece descargar, las imágenes siguientes muestran los mismos vuelos en el mismo orden.

| Inicio aprox. en PC | Tiro de muestra | Altura | Critter mostrado |
| --- | --- | --- | --- |
| 0 s | Good con Fuerza 0 | 15 · Plaza | ButterBlob · Common · Normal |
| 3 s | Perfect con Fuerza 1 | 24 · Rooftops | BerryBear · Uncommon · Big |
| 7 s | Perfect con Fuerza 10 | 69 · Clouds | BaconDragon · Rare · Large · Diamond |
| 10 s | Perfect con Fuerza 27 | 154 · Starlight | GoldenSyrupTitan · Mythic · Huge · Gold |

![Cuatro ascensos y transformaciones en escritorio](../refs/SkyShowcase.jpg)

![Los mismos cuatro lanzamientos en el simulador móvil](../refs/SkyShowcase-mobile.jpg)

### Qué demuestran las capturas

En Roblox Studio se colocó al jugador junto a Mint 02 de Breakfast. Se calculó cada trayectoria con `FlipContract.Flight` y se enviaron eventos de presentación con especies, tamaños y skins fijos. El HUD de Fuerza conserva el valor del perfil de prueba. En el juego normal el servidor valida el tiro, calcula la altura y sortea el premio. El pool sigue siendo acumulativo. Llegar a Clouds permite obtener también especies de las dos franjas anteriores.

Las capturas permiten revisar encuadre, gestos, transiciones y legibilidad. La cámara volvió a Custom con campo de visión de 70° al terminar los cuatro vuelos en escritorio. Studio avisó que el guardado estaba inactivo. Quedan por evaluar el sonido en juego, el tiempo real de progresión, la retención, varios jugadores a la vez y el rendimiento en hardware móvil.

## Mapa y código

Vistas de la etapa anterior del mismo mapa · [Plaza](../refs/Sunrise-Plaza.jpg) · [Puestos de Breakfast](../refs/Sunrise-Breakfast.jpg) · [Huerto](../refs/Sunrise-Orchard.jpg)

| Pregunta | Archivos |
| --- | --- |
| ¿Cómo se juega el primer minuto? | [Control de tiro](../src/client/FlipController.client.luau), [HUD](../src/client/ProgressHud.client.luau), [mapa](../src/server/ZoneMap.luau) |
| ¿Qué determina la altura y qué se gana? | [Fórmulas y umbrales](../src/shared/FlipContract.luau), [validación y premios](../src/server/FlipService.luau) |
| ¿Se entiende la transformación? | [Secuencia](../src/client/FlipPresentation.client.luau), [formas y gestos](../src/client/CritterMorph.luau), [efectos](../src/client/FlipEffects.luau) |
| ¿Cómo cambia el entorno? | [Cámara](../src/client/SkyCamera.luau), [escenografía](../src/client/SkyScenery.luau), [audio](../src/client/MarketAudio.luau) |
| ¿Qué motiva el siguiente tiro? | [Colección](../src/client/CollectionController.client.luau), [torre](../src/server/TowerService.luau), [mejoras](../src/shared/ProgressionContract.luau), [Rebirth](../src/server/RebirthService.luau) |

Los modelos de vuelo son provisionales y están hechos con piezas de Studio. [Catálogo y tiro suave](SKY-CATALOG.md) describe propuestas pendientes. Para distinguir la implementación del diseño original, consulta [decisiones](DECISIONS.md), [estado de módulos](MODULES.md) y el código de esta rama.

## Crítica solicitada

1. Mira primero los videos sin consultar el diseño. ¿Qué entiendes del objetivo, del premio y del motivo para volver a lanzar?
2. Identifica dónde se pierde de vista el pancake, cuándo se reconoce cada especie y qué tapa el HUD en móvil. Señala segundos concretos.
3. Sigue en el código el recorrido desde el primer tiro hasta el primer ingreso de Syrup. Busca pasos confusos, tiempos muertos y decisiones que parezcan iguales.
4. Ordena los cinco cambios de mayor impacto. Para cada uno incluye evidencia, efecto en el jugador, cambio mínimo y cómo comprobarlo en una partida de 20 minutos. Distingue observaciones de hipótesis que requieran jugar.

## Comparación más reciente de Rooftops y Clouds

[Plan, capturas y dos vuelos sin HUD](CLOUD-TRANSITION.md). La muestra baja usa el paisaje real de Breakfast. En la alta, el pancake roza una nube y conserva la crema durante la bajada antes de transformarse.
