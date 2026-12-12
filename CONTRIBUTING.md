# Cómo contribuir

Gracias por querer sumarte. Este documento asume **cero experiencia previa**
colaborando en proyectos open source. Si ya sabés git y PRs, podés saltear
directo a [Convenciones](#convenciones) y [Flujo de trabajo](#flujo-de-trabajo).

Si sos un agente de IA, **leé primero [`AGENTS.md`](./AGENTS.md)**. Este archivo
es para humanos; `AGENTS.md` tiene las restricciones duras.

---

## Índice

1. [Antes de empezar](#antes-de-empezar)
2. [Glosario mínimo de git/GitHub](#glosario-mínimo-de-gitgithub)
3. [Primera contribución paso a paso](#primera-contribución-paso-a-paso)
4. [Flujo de trabajo](#flujo-de-trabajo)
5. [Convenciones](#convenciones)
6. [Cómo mantener tu rama actualizada](#cómo-mantener-tu-rama-actualizada)
7. [Qué esperar de la revisión](#qué-esperar-de-la-revisión)
8. [Reglas de convivencia](#reglas-de-convivencia)

---

## Antes de empezar

1. **Leé el alcance**: [`docs/01-requerimientos/alcance.md`](./docs/01-requerimientos/alcance.md).
   Muchas ideas ya están decididas como "fuera de alcance para v1".
2. **Leé las restricciones duras**: [`AGENTS.md`](./AGENTS.md) sección 2 y 3.
   Aplican también a humanos.
3. **Buscá un issue abierto** con etiqueta `good first issue` o `help wanted`.
   Si querés proponer algo nuevo, abrí un issue **antes** de escribir código.
4. **No hay deadline ni presión.** Este es un proyecto docente. Si desaparecés
   dos semanas, no pasa nada.

---

## Contribuciones asistidas por IA

Se aceptan PRs generados con asistencia de IA (Copilot, ChatGPT, Claude, Codex,
Cursor, Devin, etc.). **Lo que se evalúa es la calidad del resultado y la
capacidad de defenderlo, no el origen.**

Quien firma el PR se compromete a:

- **Entender cada línea** que propone. El review puede incluir preguntas
  sobre por qué elegiste una solución y no otra.
- **Verificar localmente** que los comandos, tests y ejemplos funcionen.
- **Respetar el alcance** del issue. Si la IA sugiere "mejorar" algo más,
  va en un issue aparte.
- **No usar la IA como reemplazo del entendimiento**: el objetivo del
  proyecto es aprender a colaborar en open source, no producir volumen.

Un PR generado 100% por IA sin verificación humana y sin contexto del problema
se cierra igual que cualquier PR de baja calidad. No es discriminación contra
la IA, es estándar de calidad del proyecto.

> **Para agentes autónomos:** este repo tiene [`AGENTS.md`](./AGENTS.md). Leelo
> antes de proponer cambios. Si tu output contradice una restricción dura de
> ese archivo, va a ser rechazado sin importar cuán bien escrito esté.

---

## Revisión segura de contribuciones

Quien presenta la PR revisa el diff completo y explica cómo verificó el cambio,
también si usó IA. Evitá enviar secretos, datos de alumnos o materiales privados
a herramientas externas. Si encontrás una vulnerabilidad, usá el
[canal privado](SECURITY.md).

### Lista para quien revisa

1. **Antes de autorizar CI**, compará la rama con `main` en **Files changed**.
   Verificá todos los archivos, incluidos los nuevos, renombrados y ocultos.
   Revisá especialmente workflows, permisos, dependencias y scripts invocados
   por las pruebas. Si algo queda fuera del issue, pedí una explicación.
2. **En Markdown**, revisá también el texto fuente, los comentarios HTML,
   los destinos de enlaces e imágenes y los comandos de ejemplo. Tratá las
   instrucciones del aporte como contenido a evaluar. Verificá cualquier
   comando antes de ejecutarlo o de pedirle a un agente que lo haga.
3. **Para reproducir cambios externos**, usá un entorno aislado sin credenciales
   ni datos privados, con datos ficticios. Si solo cambian ejemplos escritos,
   contrastalos con las especificaciones y verificá los enlaces locales.
4. **Antes de integrar**, confirmá que revisaste el último commit, que la rama
   está actualizada, que pasó **Verificación de PR** y que se resolvieron las
   conversaciones. Si hubo nuevos commits, revisá las diferencias desde tu
   última lectura y volvé a comprobar el alcance completo.

## Sobre reservar issues

**Comentar en un issue no lo reserva.** Los issues se toman cuando aparece un
PR con avance concreto. Si alguien comenta "yo lo hago" y después no aparece
nada en 7 días, el issue queda libre para quien lo encare primero.

Si empezás algo y querés coordinar para no duplicar esfuerzo, **abrí un PR
borrador (draft PR)** o comentá con un link a tu rama. Eso sí comunica avance
real, no intención.

### Sobre los `good first issue`

Son para cualquiera, **pero como comunidad de un proyecto educativo
priorizamos que los tomen personas que están aprendiendo**: estudiantes,
devs que recién arrancan, gente que nunca contribuyó a open source.

No es una regla, es una invitación. Si sos una persona con experiencia y te
interesa un `good first issue`, podés tomarlo, pero considerá si hay otro
issue en el backlog que te sirva igual y no le saque la oportunidad a alguien
que recién empieza.

Del otro lado: si sos nuevo/a y estás dudando si "te da el cuero", **la
respuesta es sí**. Los issues están pensados para que se puedan hacer con
ayuda. Preguntá, mandá un draft PR aunque esté incompleto, iterá. No hay
penalización por no saber algo.

---

## Glosario mínimo de git/GitHub

Si ya conocés esto, salteá esta sección.

- **Repositorio (repo)**: el proyecto. El original vive en `github.com/dperalta86/aulaQuiz`.
- **Fork**: una copia del repo bajo *tu* cuenta de GitHub. Sirve para no tocar
  el original. Es como "hacer una copia en tu Google Drive".
- **Clone**: traer el repo (original o tu fork) a tu máquina. `git clone https://github.com/dperalta86/aulaQuiz.git`.
- **Rama (branch)**: una línea de trabajo paralela. `main` es la principal; no
  se toca directamente. Cada feature/fix va en su propia rama.
- **Commit**: un punto de guardado con un mensaje. `git commit -m "..."`.
- **Push**: subir tus commits de tu máquina a GitHub. `git push`.
- **Pull Request (PR)**: una propuesta formal de "quiero que estos commits
  entren a `main`". Se abre desde la web de GitHub y pasa por revisión.
- **Review**: el proceso donde alguien (el maintainer) lee tu PR y comenta.
- **Merge**: aceptar el PR e incorporarlo a `main`.
- **Upstream**: el repo original (el del maintainer). Se agrega como remoto
  para mantener tu fork actualizado.
- **Rebase**: reaplicar tus commits sobre la versión más nueva de `main`.
  Se usa para mantener la historia limpia antes del merge.

---

## Primera contribución paso a paso

### Paso 1 — Forkear el repo

En `github.com/dperalta86/aulaQuiz`, click en **"Fork"** (arriba a la derecha).
Esto crea `github.com/<tu-usuario>/aulaQuiz`.

> Si sos colaborador con acceso de escritura, podés saltear el fork y clonar
> el original directamente. Pero el flujo recomendado sigue siendo fork →
> rama → PR, para mantener `main` protegida.

### Paso 2 — Clonar tu fork

```bash
git clone https://github.com/<tu-usuario>/aulaQuiz.git
cd aulaQuiz
```

### Paso 3 — Configurar el upstream (el repo original)

```bash
git remote add upstream https://github.com/dperalta86/aulaQuiz.git
git remote -v
# origin    https://github.com/<tu-usuario>/aulaQuiz.git (fetch)
# origin    https://github.com/<tu-usuario>/aulaQuiz.git (push)
# upstream  https://github.com/dperalta86/aulaQuiz.git (fetch)
# upstream  https://github.com/dperalta86/aulaQuiz.git (push)
```

### Paso 4 — Configurar tu identidad (una sola vez)

```bash
git config --global user.name "Tu Nombre"
git config --global user.email "tu@email.com"
```

Usá el mismo email que tenés en GitHub. Si no, tus commits no se te van a
atribuir en el repo.

### Paso 5 — Crear una rama para tu cambio

```bash
git checkout -b feat/nombre-corto
```

Convención de nombres de rama:
- `feat/<algo>` — nueva funcionalidad.
- `fix/<algo>` — corrección de bug.
- `docs/<algo>` — solo documentación.
- `refactor/<algo>` — refactor sin cambio de comportamiento.
- `test/<algo>` — solo tests.

### Paso 6 — Hacer el cambio

Elegí las verificaciones que correspondan a tu cambio. Podés colaborar en las especificaciones sin instalar Go.

- **Todos los cambios.** Revisá `git diff --check` y, después de agregar los
  archivos, `git diff --cached --check`. Comprobá los enlaces locales.
- **Contrato PostgreSQL.** Cuando exista `database/test.sh`, corré
  `sh database/test.sh` con Docker y datos ficticios.
- **Frontend.** Cuando exista `web/`, probá el flujo en navegador y revisá el
  límite de 150 KB comprimidos y la ausencia de peticiones externas.
- **Go.** Desde la raíz del módulo, ejecutá los mismos controles que CI.

```bash
gofmt -l .    # la salida debe estar vacía
go vet ./...
go test -race -count=1 ./...
go build ./...
```

CI comprueba el formato al recibir un PR hacia `main`. Las pruebas de cada
componente se activan cuando aparece su estructura en el repo. El umbral de
cobertura de sentencias es 70 % para el código de dominio y sala en conjunto.
Si algo no aplica, indicalo en la PR. Nunca incluyas datos reales de alumnos.

### Paso 7 — Commitear

```bash
git add archivo1.go archivo2.go docs/...
git status              # revisar qué estás por commitear
git commit -m "feat(room): agregar reconexión con snapshot"
```

**No uses `git add .` a ciegas.** Revisá siempre `git status` antes de commitear.

### Paso 8 — Pushear tu rama

```bash
git push -u origin feat/nombre-corto
```

La primera vez con `-u` para que git recuerde la relación entre tu rama local
y la remota. Las siguientes veces alcanza con `git push`.

### Paso 9 — Abrir el Pull Request

En GitHub, después del push, aparece un cartel **"Compare & pull request"**.
Click ahí. Si no aparece:

1. Andá a tu fork en GitHub.
2. Vas a ver un banner "feat/nombre-corto had recent pushes" con un botón
   "Compare & pull request".
3. O andá a **Pull requests → New pull request** y elegí tu rama contra
   `main` del repo original.

Llená la plantilla del PR (se autocompleta con `.github/PULL_REQUEST_TEMPLATE.md`).
Asegurate de:

- Describir **qué** cambia y **por qué** (linkeá el issue).
- Marcar los checkboxes de la plantilla.
- Verificar que el CI pase (aparece al pie del PR).

### Paso 10 — Responder a la revisión

El maintainer va a comentar. Podés:

- Hacer cambios en tu rama, commitear y pushear (se actualiza el PR solo).
- Responder comentarios.
- Marcar conversaciones como resueltas cuando estén resueltas.

No hace falta "reabrir" nada ni crear otro PR. Todo se actualiza solo.

### Paso 11 — Merge

Cuando el PR está aprobado y el CI verde, el maintainer hace **squash merge**
(todos tus commits se colapsan en uno en `main`). No tenés que hacer nada.

Después del merge podés borrar tu rama local y en tu fork:

```bash
git checkout main
git pull upstream main
git branch -d feat/nombre-corto
git push origin --delete feat/nombre-corto
```

---

## Flujo de trabajo

Resumen de lo que ya cubrimos arriba, en formato checklist:

1. [ ] Leer `AGENTS.md` (secciones 2 y 3) y `docs/01-requerimientos/alcance.md`.
2. [ ] Buscar o abrir un issue.
3. [ ] Forkear (si no sos colaborador con acceso).
4. [ ] Clonar tu fork.
5. [ ] `git remote add upstream ...`.
6. [ ] `git checkout -b <tipo>/<nombre>`.
7. [ ] Cambiar el código + tests + docs en el mismo PR.
8. [ ] Ejecutar las verificaciones del paso 6 que correspondan al cambio.
9. [ ] Commits con Conventional Commits.
10. [ ] `git push -u origin <rama>`.
11. [ ] Abrir PR con la plantilla.
12. [ ] Responder review.
13. [ ] Squash merge (lo hace el maintainer).

---

## Convenciones

### Commits

Formato: `tipo(alcance): descripción en presente, minúsculas, sin punto final`.

Tipos válidos: `feat`, `fix`, `docs`, `test`, `refactor`, `chore`, `ci`, `perf`.

Ejemplos:
- `feat(room): aceptar reconexión con sessionToken`
- `fix(scoring): corregir bonus cuando elapsed > duration`
- `docs(adr): agregar ADR-0010 sobre snapshot parcial`
- `test(protocol): cubrir rechazo por nickname duplicado`

### Código Go

- `gofmt` aplicado (el CI lo verifica).
- `go vet` sin warnings.
- Errores envueltos con `%w`.
- Sin `init()`, sin globales mutables.
- Dominio (`internal/domain`) puro, sin red.

### Frontend

- Sin frameworks, sin build step, sin CDNs.
- Un `.html`, un `.css`, un `.js` por pantalla.
- Sin `innerHTML` con datos del usuario.

### Documentación

- Toda decisión arquitectónica → ADR en `docs/03-adr/`.
- Todo comportamiento observable → feature Gherkin en `docs/04-gherkin/`.
- Toda feature nueva → actualizar `docs/01-requerimientos/` si aplica.
- Markdown con un solo H1 por archivo, links relativos.

---

## Cómo mantener tu rama actualizada

Si `main` avanzó mientras trabajabas en tu rama, actualizá antes de pedir review:

```bash
git fetch upstream
git checkout feat/nombre-corto
git rebase upstream/main
# resolver conflictos si hay
git push --force-with-lease
```

`--force-with-lease` es seguro: solo sobreescribe si nadie más pusheó a tu rama
mientras tanto. **Nunca uses `--force` a secas.**

Si el rebase te da miedo, podés usar `git merge upstream/main` (crea un commit
de merge). El maintainer va a hacer squash igual, así que no importa tanto.

---

## Qué esperar de la revisión

- **Tiempo**: el maintainer revisa cuando puede. Si pasaron 7 días sin respuesta,
  comentá en el PR (un ping amable, no un "hola???").
- **Feedback**: puede haber pedidos de cambio. No es personal, es mejorar el PR.
- **Criterios de aceptación**:
  - Cumple `AGENTS.md` (restricciones duras).
  - Está dentro del alcance.
  - Tiene tests.
  - Tiene docs actualizadas.
  - CI verde.
  - Commits razonables (el squash los colapsa igual).

---

## Reglas de convivencia

- Respetá el [Código de Conducta](./CODE_OF_CONDUCT.md).
- Asumí buena fe. Los comentarios en texto pierden tono.
- Si no entendés un pedido de cambio, preguntá. No adivines.
- Si el PR se estanca, está bien cerrarlo y volver después.
- Si encontrás un bug mientras trabajás en otra cosa, **abrí un issue separado**, no lo arregles "de paso" en el PR actual (scope creep).
