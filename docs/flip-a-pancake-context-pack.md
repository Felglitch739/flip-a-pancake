# Flip a Pancake — Paquete de contexto anti-espagueti

> Para Felix + amigo. Los dos construyen full con IA, part-time: Felix entre semana, su amigo noches un ratito y más fines de semana.
> Objetivo: que ningún agente intente hacer el juego completo de una. Modulitos, uno por sesión, probado antes de seguir. Menos tokens, mejores outputs, cero espagueti.

**Cómo usar este archivo (5 minutos):**
1. Crea el repo del juego (Git desde el día 1, aunque sea privado).
2. Copia los bloques de la sección 3 como archivos reales en la raíz del repo.
3. Conecta **un solo** agente escritor a Studio (sección 2). El otro planea/revisa, no edita lo mismo.
4. Cada sesión: elige **un** módulo de la lista (sección 5), pega el prompt plantilla (sección 4) y no dejes que se salga de ahí.
5. Tu vault de Obsidian no se pega entero nunca: se destila a skills cortas (sección 6).

---

## 1. Diagnóstico honesto: por qué se te hizo espagueti antes

No fue que Codex sea malo. Fue el patrón:

- **Prompt gigante = arquitectura inventada.** Si pides "hazme el juego", el agente inventa estructura, nombres y sistemas que el siguiente prompt reescribe distinto. A la tercera vuelta nadie sabe qué manda.
- **Sin fuente de verdad.** Cada sesión nueva el agente re-descubre el proyecto leyendo archivos al azar: quema tokens y llega a conclusiones distintas.
- **Sin verificación visual.** El código "compila" pero el modelo se ve feo, el VFX no se nota en móvil y el flip no se siente. Eso no se arregla con más prompt, se arregla con un loop de ver → corregir (sección 7).
- **Juice al final = juice nunca.** Si la jugabilidad se siente plana, no es falta de sistemas: es falta de feedback en los primeros 100 ms de cada acción.

La cura no es un modelo "10 veces mejor". Es: contexto chico y fijo + módulos con contrato + verificación obligatoria. Con eso, Codex que ya tienes conectado rinde; Claude sería un upgrade después, no el requisito para empezar.

---

## 2. Tu setup real: quién está conectado a Studio y cómo comprobarlo

Dato clave del research: **Roblox Studio ya trae un servidor MCP nativo**. No necesitas plugins raros para conectar un agente: en Studio abres **Assistant → … → Manage MCP Servers → Enable Studio as MCP server**, y ahí mismo hay **Quick connect** para Claude Code, Claude Desktop, **Codex CLI**, Cursor, Gemini CLI, VS Code y **Antigravity**. O sea: los dos *pueden* estar conectados de verdad; la duda es cuál lo está hoy en tu compu.

### Test de 2 minutos para salir de dudas (hazlo con cada agente por separado)

Pega esto en Codex, y luego lo mismo en Antigravity, con Studio abierto en un place de prueba:

```text
Sin editar nada: lista las instancias de Studio conectadas por MCP,
dime el nombre del place abierto y los servicios de primer nivel del DataModel.
Si no tienes herramientas MCP de Roblox Studio, dilo explícitamente.
```

- Si responde con el nombre real de tu place y el árbol (Workspace, ServerScriptService, ReplicatedStorage…): **está conectado de verdad** vía MCP.
- Si responde leyendo archivos de tu carpeta, o dice que no puede ver Studio: solo está dejando/modificando archivos. Eso también sirve (con Rojo, abajo), pero no es conexión en vivo.

### Regla de oro anti-pisadas

| Rol | Quién | Qué hace |
|---|---|---|
| **Escritor** (uno a la vez, no uno fijo) | Cualquiera: Codex, Antigravity o Claude — el que tenga usage en ese momento | Edita scripts e instancias en Studio / archivos del repo. Si se acaba el usage de Codex, se sigue con Antigravity, y viceversa. Nunca dos escritores al mismo tiempo |
| **Planeador / revisor** | El otro (Antigravity o ChatGPT) | Planea módulos, revisa diffs, escribe specs. **No edita los mismos archivos mientras otro escribe** |
| **Blender** | Agente con Blender MCP, por sesiones separadas | Modela un asset a la vez con el loop de referencia (sección 7.1) |

Dos agentes editando lo mismo = espagueti garantizado, aunque cada uno sea bueno.

### Rojo sí o no

- **Con MCP nativo** el agente edita directo en Studio. Rápido para empezar.
- **Con Rojo** los archivos `.luau` en tu repo son la fuente de verdad y se sincronizan a Studio. Mejor para Git, para trabajar tú y tu amigo sin pisarse, y para que el agente lea código como archivos normales (más barato en tokens que explorar el DataModel).
- Recomendación para ustedes dos: **repo + Rojo para scripts, MCP para inspeccionar/playtest/screenshots**. Si Rojo se les hace pesado la primera semana, empiecen solo MCP pero con Git guardando el `.rbxl` y este paquete de contexto en el repo. Lo que no es negociable: una sola fuente de verdad por cosa. Si un script vive en archivo (Rojo), nadie lo edita a mano en Studio, y viceversa.

---

## 3. Los archivos del paquete (copy-paste tal cual)

Principio de context engineering que salió en el research: el archivo que se carga **siempre** debe ser flaco (menos de ~80-100 líneas). Un `AGENTS.md` gigante se reenvía en cada turno y quema tokens toda la sesión, además de diluir las reglas importantes. Lo profundo va en archivos que se leen **solo cuando la tarea lo necesita** (progressive disclosure): `docs/` y `skills/`.

Estructura del repo:

```text
flip-a-pancake/
├── AGENTS.md            ← siempre cargado, flaco (<80 líneas)
├── CLAUDE.md            ← shim de 5 líneas que apunta a AGENTS.md
├── docs/
│   ├── GAME_CONTEXT.md  ← qué es el juego (se lee al planear, no siempre)
│   ├── MODULES.md       ← backlog de modulitos con estado
│   └── DECISIONS.md     ← decisiones tomadas, para no re-discutirlas
├── skills/              ← playbooks on-demand (sección 6 y 7)
│   ├── roblox-modeling.md
│   ├── roblox-vfx-sfx.md
│   └── roblox-juice.md
└── src/                 ← código Luau (Rojo) o notas si van solo-MCP
```

### 3.1 `AGENTS.md` — el contrato (esto es lo que evita el espagueti)

```markdown
# Flip a Pancake — Agent Contract

## What this is
Roblox simulator: flip pancakes on a timing bar -> earn critters ->
critters stack on your tower and generate Syrup (incl. offline) ->
buy pans/batter -> rebirth -> new zones. Full design: docs/GAME_CONTEXT.md
Module backlog + status: docs/MODULES.md. Decisions: docs/DECISIONS.md

## Hard rules (never break)
1. ONE module per session. The human names the module. Do not build,
   refactor, or "improve" anything outside it. If you spot a problem
   elsewhere, report it in one line and keep going.
2. Read before writing: read the module's existing files + its contract
   in docs/MODULES.md. Never rewrite a working module to add a feature.
3. Server is authoritative. Client sends intent only (RemoteEvent).
   Server validates, rolls RNG, grants currency/critters, saves data.
   Never trust client numbers. Prefer RemoteEvent over RemoteFunction.
4. Data only via ProfileStore. Never raw DataStore calls.
5. No new dependencies, frameworks, or folders without asking first.
   Framework-less Luau: explicit requires, module singletons.
   (Knit is archived — do not use it.)
6. Small diffs. If your change touches >3 files or >200 lines,
   stop and propose a split before writing code.
7. Verify or it didn't happen: playtest in Studio, read console output,
   screenshot visual changes. Report what you verified and what you didn't.
8. Never invent asset IDs, prices, or odds. Use docs/GAME_CONTEXT.md
   values; if missing, ask or leave a TODO constant.
9. Juice is client-side only, triggered by server-confirmed events.
   Never shake the character, never pause the server simulation.

## Luau conventions
- `--!strict` in shared modules; type annotations on public functions.
- task.wait/spawn/delay only (no wait/spawn/delay globals).
- Set Instance.Parent LAST, after all properties.
- Every connection/instance has an owner and a cleanup path (Trove).
- One file = one thing. File name = module name, PascalCase.
- Services at top via game:GetService(...).

## Layout (Rojo)
- src/server/  -> ServerScriptService (services, ProfileStore)
- src/client/  -> StarterPlayerScripts (controllers, UI, juice)
- src/shared/  -> ReplicatedStorage (config, types, remotes)
- Assets/models live in Studio/ServerStorage, not in code.

## Definition of done (per module)
- [ ] Works in a fresh playtest, no console errors
- [ ] Server validation tested (try to cheat it once)
- [ ] Mobile viewport checked (small screen, touch target >= 44px)
- [ ] docs/MODULES.md status updated, DECISIONS.md if a decision was made
- [ ] Human reviewed the diff before commit
```

### 3.2 `CLAUDE.md` — shim (si compras Claude después, ya está listo)

```markdown
# Flip a Pancake
Read AGENTS.md first — it is the contract for every agent.
Design: docs/GAME_CONTEXT.md · Backlog: docs/MODULES.md
Load skills/*.md only when the task matches (modeling / vfx-sfx / juice).
```

La gracia: `AGENTS.md` lo leen Codex, Antigravity, Claude Code y Cursor. Un solo contrato, cero duplicación. Si mañana cambias de agente, no reescribes nada.

### 3.3 `docs/GAME_CONTEXT.md` — el juego en una página

```markdown
# Flip a Pancake — Game Context (source of truth for design values)

## Loop (30 seconds)
Stand at griddle -> timing bar sweeps -> tap to flip ->
Perfect / Good / Burnt -> critter chance (Perfect = rare boost) ->
critter joins your pancake tower -> tower generates Syrup/sec,
including offline -> spend Syrup on pans + batter -> rebirth at
25,000 Syrup -> zones: Breakfast -> Brunch -> Dessert Bar.

## MVP scope (nothing beyond this until it ships)
- 1 currency: Syrup. 12 critters, 4 rarities + 1 secret.
- 3 pans, 3 batters (multipliers). 1 rebirth. Leaderboard.
- Offline earnings (capped). 3 gamepasses + ~6 dev products.
- NOT in MVP: trading, pets following, minigames, second currency.

## Critters (name / rarity / base odds / Syrup per sec)
<!-- Fill from the PRD table. Agents must copy values from here,
     never invent them. Odds shown to players must match server rolls. -->

## Economy anchors
- First critter: < 60 seconds from spawn. First upgrade: < 3 min.
- Rebirth: 25,000 Syrup. Offline cap: 8 hours.
- Paid luck must disclose odds (Roblox policy). No paid RNG without
  visible probabilities.

## Visual identity
Chunky stylized, saturated breakfast colors, big readable shapes.
Thumbnail must show only what exists in-game on day 1 (no clickbait).
Reference images: refs/ folder (mockups + thumbnail concept).

## Team & cadence
2 people, part-time, async. Felix: systems/server. Friend: art/UI/
thumbnail, nights + weekends. Weekly update target once live;
event slot Saturday 3 PM ET.
```

### 3.4 `docs/MODULES.md` — el backlog que manda

Cada módulo lleva: qué hace, su contrato (entradas/salidas), qué NO toca, y cómo se prueba. El agente lee solo la fila del módulo de hoy. Eso es lo que ahorra tokens de verdad: no lee todo el juego, lee su modulito.

```markdown
# Modules — one per session, in order
Status: TODO | DOING | DONE (date) | BLOCKED (why)

## M01 DataService (server)
ProfileStore wrapper. Load/save Syrup, critters, upgrades, rebirth,
lastSeen. Contract: GetProfile(player) -> profile | nil.
NOT: no game logic, no UI. Test: join/leave/rejoin keeps data;
kill server mid-save, data survives.

## M02 FlipService (server) + timing bar (client)
Client sends FlipIntent with timing value; server validates cooldown
+ zone, rolls Perfect/Good/Burnt + critter, returns result event.
NOT: no currency math beyond granting, no VFX yet (M08).
Test: spam clicks / fake Perfect from client -> server rejects.

## M03 Tower + Syrup/sec (server) / tower render (client)
Critters stack as layers; income ticks server-side; offline calc
from lastSeen, capped 8h. Test: leave 10 min (mock clock), return,
correct Syrup. Tower looks right with 1 / 12 / 50 layers.

## M04 Shop: pans + batter (server validate, client UI)
## M05 Rebirth (server) + confirmation UI
## M06 Zones unlock (Breakfast/Brunch/Dessert) + teleport pads
## M07 Leaderboard + HUD (Syrup counter, per-sec, rebirth progress)
## M08 Juice pass: flip feedback (see skills/roblox-juice.md)
## M09 Critter models batch (Blender, see skills/roblox-modeling.md)
## M10 VFX/SFX pass (see skills/roblox-vfx-sfx.md)
## M11 Monetization: passes + products, ProcessReceipt server-side,
       idempotent grants, odds UI for paid luck
## M12 Onboarding: first-60-seconds arrows/prompts, no text walls
```

Orden pensado para ustedes: M01–M03 es el corazón y lo puede hacer Felix entre semana; M09 (modelos) y UI de M04/M07 es trabajo perfecto de noches/fin de semana para tu amigo, sin bloquearse. Se juntan el fin a integrar y playtestear.

### 3.5 `docs/DECISIONS.md` — para no re-discutir

```markdown
# Decisions (append-only; agents must not re-litigate these)
- 2026-12-23 Framework-less Luau + ProfileStore. No Knit (archived).
- 2026-12-23 One writer agent AT A TIME, not one fixed agent. Codex, Antigravity/Gemini, and Claude all have write access; switch when one runs out of usage (e.g. Codex out, continue with Antigravity). Never two writers at the same time.
- 2026-12-23 Syrup is the only MVP currency. Rebirth at 25,000.
```

---

## 4. Prompts plantilla (cortos a propósito)

El ahorro de tokens no viene de prompts cortos sin contexto; viene de **contexto fijo en archivos + prompt de tarea chico**. Pega solo esto por sesión:

### 4.1 Sesión normal de módulo

```text
Module: M02 (docs/MODULES.md). Read AGENTS.md + the M02 entry only.
Plan first in <=10 lines: files you'll touch, contract, how you'll test.
Wait for my OK, then implement only M02. Playtest, read console,
screenshot the timing bar, and report: changed / verified / not verified.
```

El "plan first, wait for OK" es el freno anti-espagueti más barato que existe: si el plan toca 9 archivos, lo paras antes de que escriba una línea.

### 4.2 Cuando el agente se quiere salir del módulo

```text
Stop. That's outside M02. Note it in docs/MODULES.md as a new TODO
and finish M02 only.
```

### 4.3 Revisión (el segundo agente, o tú)

```text
Review this diff against AGENTS.md rules 1-9 and the M02 contract.
Only report violations and bugs, with file:line. Do not rewrite code.
```

### 4.4 Cierre de sesión (5 líneas que ahorran la siguiente sesión)

```text
Update docs/MODULES.md status for M02 and append any decision to
docs/DECISIONS.md. Summarize in <=5 lines: done, verified, next module.
```

### Reglas de higiene de tokens

- **Sesión nueva por módulo.** Una sesión eterna arrastra todo el historial en cada turno. Cierras, actualizas `MODULES.md`, y la siguiente sesión arranca limpia leyendo 2 archivos chicos.
- **Nunca pegues la vault ni el PRD entero** en el prompt. Apunta al archivo y a la sección: "lee M02", no "lee todo".
- **Pide diffs, no archivos completos** de vuelta. "Show the diff" cuesta una fracción de reimprimir el módulo.
- **Errores: pega solo el error y las 10 líneas alrededor**, no todo el Output.
- Si el agente lleva 2 intentos fallando lo mismo, para: casi siempre falta contexto en el contrato, no más intentos. Arregla `MODULES.md` y reintenta en sesión nueva.

---

## 5. Flujo semanal para dos personas part-time

| Cuándo | Quién | Qué |
|---|---|---|
| Entre semana | Felix | 1 módulo de sistemas por sesión (M01→M03→M05…) |
| Noches un ratito | Amigo | 1 asset o 1 pantalla UI (M09 de a un critter, M04/M07 UI) |
| Fin de semana | Los dos | Integrar, playtest juntos 20 min, decidir el siguiente módulo, commit |
| Siempre | El que termina | Actualiza `MODULES.md` antes de cerrar. Sin eso, el otro arranca ciego |

Git: rama por módulo (`m02-flip-service`), merge el fin de semana. Si los dos tocan el mismo archivo, es señal de que el módulo estaba mal partido.

---

## 6. Tu vault de Obsidian y los Discords: destilar, no pegar

Tienes chingos de `.md` de skills/tips de Roblox de dos Discords. Eso vale oro **si** entra al repo destilado; pegado crudo quema tokens y trae reglas contradictorias de 5 autores distintos.

Proceso de destilado (una tarde, una vez):

1. **Inventario rápido:** agrupa por tema (modelado, VFX, SFX, UI, monetización, anti-exploit). Borra duplicados sin piedad.
2. **Una skill por tema, máximo ~1 página:** solo reglas accionables ("haz X, evita Y, presupuesto Z"), nada de tutoriales largos. Si una nota no cambia lo que el agente hace, fuera.
3. **Formato skill** (lo leen Codex/Claude/Antigravity on-demand):

```markdown
---
name: roblox-vfx-sfx
description: Use when adding particle effects or sounds in Flip a Pancake.
---
# Reglas duras
- ...
# Recetas probadas
- ...
# Errores que ya cometimos
- ...
```

4. **Lo demás se queda en Obsidian** como biblioteca personal. El repo solo lleva lo que el agente necesita para *este* juego.
5. **Ojo con licencias:** skills/vaults compartidas en Discord y packs de VFX/SFX gratuitos — revisa los términos de cada pack antes de publicar el juego con esos assets. "Gratis para descargar" no siempre es "gratis para juego comercial". Anota la fuente y licencia de cada asset en `docs/ASSETS.md` (asset, fuente, licencia, fecha). Te toma 10 segundos por asset y te salva de un takedown.

Las tres skills de la sección 7 ya vienen destiladas del research de hoy: úsalas como base y métele lo mejor de tu vault encima, no al revés.

---

## 7. Lo que no te salió con Codex: modelado, VFX/SFX y jugabilidad chida

Diagnóstico: esas tres cosas no fallan por código, fallan porque el agente trabaja **ciego**. Sin referencia visual, sin ver el resultado y sin presupuesto técnico, produce lo genérico. Cada una tiene su loop correcto:

### 7.1 Modelado de objetos (`skills/roblox-modeling.md`)

Regla madre del research: **nunca modelar un asset serio solo desde texto**. El loop que funciona es referencia → script → render → comparar → corregir.

1. **Referencia primero.** Guarda la imagen en `refs/<asset>.png` (tus mockups ya sirven para pancake, sartén, critters). El agente mide proporciones y muestrea colores reales de la imagen, no inventa hex.
2. **Build como script `bpy` reutilizable** en el repo (`build_<asset>.py`), no comandos sueltos en consola. Así cada corrección es editar y re-correr, no empezar de cero.
3. **Render desde el mismo ángulo** que la referencia, lado a lado en una imagen. Lista diferencias concretas (proporción, color, pieza faltante) y corrige. Repite hasta que no haya diferencia obvia.
4. **Presupuestos Roblox** (esto es lo que la IA ignora si no se lo das):
   - Techo de importación: ~20,000 triángulos por mesh. Objetivo real: prop chico 100–500, critter 1,000–3,000, hero prop 3,000–8,000. Lo que se repite mucho (capas de la torre) va al extremo bajo.
   - 1 unidad Blender = 1 stud; personaje ≈ 5–6 studs. Verifica tamaño al importar, no confíes en la regla.
   - Aplica transforms antes de exportar, origen en el pivote lógico (centro-abajo para props, bisagra para lo que gira: la sartén).
   - Sin n-gons, normales hacia afuera, borra caras que nadie verá.
   - Un material/textura por MeshPart (atlas de paleta compartido para los 12 critters = un solo estilo y menos draw calls). Texturas 512 para props chicos, 1024 máximo.
   - Piezas que se mueven = meshes separados (pancake que vuela, tapa, etc.).
   - **Kit modular, no el mapa entero:** modela piezas reutilizables (una capa de torre, una mesa, una sartén) e impórtalas por separado; arma el mundo en Studio duplicando. Roblox instancia el mismo mesh, así que 100 copias cuestan casi lo mismo que una.
5. **En Studio:** `CollisionFidelity` Box/Hull para props, `RenderFidelity` Automatic, y screenshot a la distancia real de cámara del jugador antes de darlo por bueno.
6. **Parts de Studio vs Blender:** bloque/cute simple = Parts. Curvo/orgánico/hero (critters, pancake con cara) = Blender con este loop.

Prompt plantilla de asset:

```text
Asset: Butter Critter. Reference: refs/butter-critter.png.
Follow skills/roblox-modeling.md. Write build_butter_critter.py,
render front + 3/4, compare side-by-side with the reference,
list differences, fix, repeat. Budget: <=2,000 tris, palette atlas,
origin bottom-center. Stop before export and show me the render.
```

### 7.2 VFX y SFX (`skills/roblox-vfx-sfx.md`)

- **Todo efecto es cliente, disparado por evento confirmado del servidor.** El servidor dice "salió critter raro", cada cliente reproduce su efecto. Cero carga al servidor, cero celebración si el servidor rechazó la acción.
- **VFX con recetas, no improvisado:** templates en `ReplicatedStorage`, clonar a un Attachment, `ParticleEmitter:Emit(n)` con el emitter apagado (no prender/apagar `Enabled` con waits), limpiar con `Debris:AddItem`. Presupuesto móvil: `Rate` bajo, `Lifetime` corto, partículas chicas — el tamaño de partícula quema GPU en teléfonos, que es donde juega tu audiencia.
- **Cosecha packs que ya tienes:** si en tus Discords/vault hay packs de VFX, el flujo bueno es meterlos a tu cuenta, leer las propiedades de cada emitter y guardarlas como recetas JSON reutilizables (tamaño/tinte ajustables), en vez de arrastrar modelos ajenos al juego. Revisa términos de cada pack (sección 6).
- **SFX desde Creator Store:** busca el sonido exacto por evento, verifica que cargue en Studio antes de comprometerte, y centralízalo en un módulo `SoundBank` + helper `Sfx.play("perfect")`. Nada de IDs regados por el código.
- **Mapa de sonidos de Flip a Pancake** (un ID por evento, pitch variado ±5% para que no canse): `flip_whoosh`, `sizzle_loop` (ambiente de plancha, bajito), `perfect_chime`, `good_pop`, `burnt_fizzle`, `critter_reveal` (escala por rareza), `syrup_collect`, `buy_click`, `rebirth_fanfare`, `ui_click`.
- **Rutas por `SoundGroup`** (Music / SFX / UI) desde el día 1: el menú de volumen después es gratis.
- **Música:** loop alegre bajito o nada. En simuladores el SFX de recompensa manda; la música que compite con el chime de Perfect resta.

### 7.3 Jugabilidad chida = juice (`skills/roblox-juice.md`)

Lo que hace adictivo a Pull a Potato / Evolve A Pet no es el loop en papel, es que **cada acción responde en 5–8 canales chiquitos dentro de ~100 ms**: sonido, burst de partículas, pop de número, squash del objeto, bump del contador, micro shake. Exagerado un instante y de vuelta a reposo.

Mapa de feedback de Flip a Pancake (esto se construye en M08, sobre el loop ya funcionando):

| Evento | Feedback (elige 2–3, agrega hasta que se lea) |
|---|---|
| Tap / flip | Whoosh + pancake squash al salir + barra flash |
| Perfect | Chime agudo + burst dorado + "+PERFECT" pop + FOV kick chiquito + hit-stop 60 ms |
| Good | Pop suave + partículas chicas |
| Burnt | Fizzle + humo gris + pancake se achata (sin castigo visual feo, es juego de niños) |
| Critter nuevo | Reveal con escala por rareza: común = pop; raro = rayos + fanfarria + cámara se acerca |
| Syrup sube | Números flotantes + contador hace bump + monedas/syrup vuela al HUD |
| Compra | Click + objeto nuevo pop con `Back` easing + confetti chico |
| Rebirth | El momento grande: explosión de confetti, fanfarria, torre se reinicia con animación |

Reglas técnicas del juice:
- **Easing siempre:** `Back Out` para pops, `Quad/Cubic Out` para asentarse. Lineal = robótico.
- **Pitch que sube en racha:** cada Perfect seguido sube `PlaybackSpeed` +0.03–0.05. Es el truco más barato y más adictivo que hay.
- **Shake:** offset de cámara en cliente (`Humanoid.CameraOffset` o `BindToRenderStep` después de la cámara), decay rápido, solo en impactos grandes. Nunca muevas el personaje.
- **Hit-stop falso:** Roblox no tiene time-scale global; se finge local: pausar la animación 50–120 ms. Solo presentación, nunca la simulación.
- **Escala por importancia:** un flip normal no merece lo mismo que un critter secreto. Si todo explota, nada se siente especial.
- **Verificación:** dispara cada evento 10 veces seguidas. Debe leerse claro, volver a reposo, no bloquear input y verse en pantalla de móvil. Respeta `GuiService.ReducedMotionEnabled`.

Y la regla de orden que te faltó antes: **primero el loop aburrido funcionando (M01–M07), luego el juice (M08–M10)**. Juice sobre mecánica rota solo esconde el problema dos días.

---

## 8. ¿Comprar Claude o no?

Veredicto con tu setup actual: **todavía no**.

- Ya tienes Codex conectado (verifícalo con el test de la sección 2) y Antigravity. El cuello de botella que describes —espagueti, modelado, VFX, jugabilidad— es de **proceso**, no de modelo. Un modelo mejor con prompts gigantes produce espagueti más rápido.
- Este paquete es agnóstico: `AGENTS.md` + skills funcionan igual en Codex, Antigravity y Claude Code. Si en 2–3 semanas, ya con módulos y contratos, sientes que Codex se atora en Luau largo o en mantener contexto, ahí sí Claude se paga solo y no pierdes nada del setup.
- Donde Claude suele brillar en game dev es en sesiones largas de código con mucha arquitectura — justo lo que este flujo evita a propósito con modulitos. Para modulitos, la diferencia se achica mucho.

Gasta primero en lo gratis: repo, contrato, test de conexión. Decide Claude con datos de tu propio proyecto, no de videos.

---

## 9. Checklist de arranque (esta semana)

- [ ] Repo creado + archivos de la sección 3 copiados
- [ ] Test MCP en Codex y Antigravity → roles asignados (escritor vs planeador)
- [ ] `refs/` con mockups + thumbnail concepto
- [ ] Vault destilada: 3 skills base (sección 7) + lo mejor de tus notas encima
- [ ] `docs/ASSETS.md` creado antes del primer asset externo
- [ ] Sesión 1: solo M01 DataService, plan primero, playtest, cierre con `MODULES.md` actualizado
- [ ] Fin de semana: playtest los dos, siguiente módulo decidido

---

## Fuentes del research

- Roblox Studio MCP nativo y Quick connect (Codex, Antigravity, Claude Code…): https://d2gbj0c64xar4a.cloudfront.net/docs/studio/mcp
- Guía MCP + Assistant 2026: https://www.aigamer.gg/guides/roblox-ai-studio-assistant-mcp
- Stack Luau 2025, ProfileStore y por qué no Knit: https://github.com/undeadpickle/roblox-project-skill/blob/HEAD/references/libraries.md
- Arquitectura server-authoritative y presupuestos de rendimiento: https://github.com/quanticsoul4772/mcp-roblox/blob/HEAD/Building%20production-quality%20Roblox%20games.md
- Game feel / juice en Roblox: https://agentlefs.com/context/rodrigo-guerraa/roblox-hub/skills/vendored/game-feel/SKILL.md
- VFX/SFX como skills (recetas y SoundBank): https://github.com/1nird/rbx-vfx-and-sfx-skills
- Modelado Blender → Roblox, presupuestos y kit modular: https://skillmd.com/skills/anthonyhanba-boop/roblox-3d-modeling
- Optimización de assets y límites de importación: https://github.com/rayluxembourg/roblox-skills/blob/HEAD/docs/ROBLOX-ASSET-OPTIMIZATION-WORKFLOW.md
- Context engineering, AGENTS.md flaco + skills on-demand: https://www.termdock.com/en/blog/context-engineering-skill-layering
- AGENTS.md/CLAUDE.md que ahorran tokens: https://buymeatokens.com/blog/claude-md-agents-md-token-efficient
