# Scripts SQL del manual

Se conservan las rutas usadas por la rúbrica, el README y el manual. Esta clasificación no modifica ni ejecuta los scripts.

## Creación de objetos: revisar antes de cualquier uso

- [postgresql.sql](postgresql.sql).
- [mysql.sql](mysql.sql).

Son archivos de referencia de la implementación; no reimportarlos completos sobre bases existentes. El bloqueo de MySQL y las limitaciones se documentan en [docs](../docs/README.md).

## Verificaciones de lectura

- [validacion_postgresql.sql](validacion_postgresql.sql) y [validacion_mysql.sql](validacion_mysql.sql).
- [validacion_historial_postgresql.sql](validacion_historial_postgresql.sql).
- [validacion_permisos_postgresql.sql](validacion_permisos_postgresql.sql) y [validacion_permisos_mysql.sql](validacion_permisos_mysql.sql).

La disponibilidad de un archivo no acredita que sus consultas se hayan ejecutado. Antes de cualquier ejecución autorizada, confirmar motor, base e identidad de sesión. Las contraseñas y respaldos privados no pertenecen a esta carpeta publicable.
