# Ramas y versiones

- `master`: desarrollo activo, lo ultimo.
- Cada release lleva un tag `vX.Y.Z` (puntero fijo a un commit, es lo que
  un partner fija en su `pubspec.yaml` con `ref: vX.Y.Z`) **y** una branch
  `release/X.Y.Z` que arranca en el mismo commit que ese tag.

La branch existe para poder backportear un fix critico a una version
vieja (ej. alguien quedo pineado a `v0.0.2` y aparece un bug ahi) sin
mezclarlo con lo que ya siguio de largo en `master`. El tag nunca se
mueve; los commits de un backport van a la branch `release/X.Y.Z`
correspondiente.

Al cortar un tag nuevo, crear tambien su branch:

```bash
git tag -a vX.Y.Z -m "..."
git branch release/X.Y.Z vX.Y.Z
git push origin vX.Y.Z release/X.Y.Z
```
