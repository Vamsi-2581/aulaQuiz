# ADR-0013 — Identidad del alumno y apodos repetidos

- **Estado:** aceptado
- **Fecha:** 2026-12-12
- **Supersede parcialmente:** [ADR-0005](ADR-0005-registro-efimero.md), solo el requisito de unicidad del apodo ingresado.
- **Referencias:** #9, RF-02, RF-03, ADR-0009 y ADR-0011.

## Contexto

En una clase de 200 alumnos puede haber varias personas llamadas Ana.
Para puntuar y reconectar hace falta distinguir sus sesiones. Para narrar
el ranking, el docente necesita nombres visibles que pueda diferenciar.

## Decisión

El servidor genera un `studentId` opaco por alta. Es la clave de las
respuestas y los puntajes en esa sala. Solo el `sessionToken` permite
recuperar la sesión. Ni el apodo ni el email sirven para recuperarla.

1. Aplicar `strings.TrimSpace` y validar entre 1 y 20 caracteres Unicode
   (puntos de código). Admitir letras, números, espacio, guion, guion bajo
   y punto. Los paréntesis quedan reservados al servidor.
2. En cada alta válida, asignar el siguiente número para esa base en la sala
   según `strings.EqualFold`. La asignación y el alta son atómicas. Un intento
   rechazado no consume un número.
3. Conservar las mayúsculas ingresadas. La primera persona recibe `Ana`, la
   segunda `ana (2)` si escribió `ana` y la tercera `ANA (3)` si escribió `ANA`.
   Aplicar el límite de 20 antes de agregar el sufijo. No truncar el resultado.
4. Conservar el contador hasta cerrar la sala, aunque expire una sesión.
   Reconectar o reemplazar una conexión recupera el mismo ID, nombre y avatar
   sin consumir otro número ni otra plaza.
5. Devolver el nombre resuelto en `student.joined` y en la vista propia de
   `room.snapshot`. Calcular `avatarSeed` a partir de ese nombre completo.
   Distintos nombres pueden coincidir visualmente (ADR-0009).

## Justificación

El sufijo distingue a los participantes al leer el ranking. La clave opaca
mantiene separado el puntaje de cada uno aunque cambie la conexión. La
comparación debe respetar la equivalencia Unicode de `EqualFold` incluso
cuando convertir a minúsculas no produce la misma clave.

## Consecuencias

- La interfaz acepta apodos repetidos y muestra el valor devuelto por el
  servidor como texto plano. Se elimina el rechazo por duplicado.
- El servidor conserva contadores efímeros por sala. Al cerrarla descarta
  apodos, contadores, tokens y respuestas individuales. Los reportes y los
  logs no incluyen identidades. Sigue vigente el resto de ADR-0005.
- La implementación debe probar altas simultáneas, espacios, variantes de
  mayúsculas, nombres al límite y recuperación de sesión.

## Alternativas consideradas

- Exigir otro apodo obliga a reintentar el ingreso.
- Mostrar nombres idénticos dificulta narrar el ranking.
- Pedir una cuenta o un email obligatorio contradice el registro efímero.
