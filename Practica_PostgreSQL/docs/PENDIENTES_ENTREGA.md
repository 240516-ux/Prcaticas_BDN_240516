# Pendientes reales de entrega

Revisión del 28/10/2026 contra la rúbrica oficial: 16 cumplidos documentalmente, 16 parciales, 23 pendientes y 1 bloqueado. No es una calificación ni una certificación remota de las bases.

## Ya atendido: no repetir

- Manual y reporte con 39 capturas útiles, fuente e inventarios conservados; índice con capítulos/subtítulos y páginas.
- Nombre Alan Cruz Baltazar y grupo 7A confirmados por el estudiante. Matrícula 240516 y docente M.T.I. Marco A. Ramírez Hernández proceden del proyecto propio.
- Indicador 54: GitHub confirma repositorio privado y rama Manual_VPS_BDs_Relacionales. Indicador 55: reporte, fuente, Compose y SQL incorporados con commits. Las dos ramas codex remotas ya fueron sustituidas y retiradas tras verificar su integración.
- No se requieren nuevas capturas de Git/Compose del VPS, pgAdmin, identidades internas ni UPDATE históricos ya documentados.

## 1. Información personal que todavía falta

Equipo y fecha real de entrega/evaluación. La fecha de revisión no se utiliza como fecha de entrega. Las conclusiones requieren que el estudiante confirme su experiencia personal (52); se conserva un borrador señalado como tal.

## 2. Pruebas y evidencias que necesitan acceso o confirmación

| Indicadores | Qué falta | Quién o qué lo permite |
|---|---|---|
| 1-4 | Habilitación, CPU/RAM/disco y cuentas/permisos del sistema del equipo | Información y consultas autorizadas del VPS |
| 11-12,15-19 | Persistencia, logs, red/firewall y clientes SQL externos con permisos comprobados | Acceso autorizado; no basta docker exec |
| 20-27 | Siete roles reales, cinco cuentas, membresías y privilegios efectivos | Administrador/cuentas autorizadas; role_name no los acredita |
| 30-32,36 | Cotejo con restricciones de clase, ejecución faltante y consistencia completa | Definiciones oficiales y pruebas autorizadas |
| 33,35-36 | Triggers y trazabilidad MySQL funcionales | Resolver 1419 con el administrador |
| 37-47 | Entrega segura de accesos y casos por actor/motor | Cuentas y enunciados oficiales; no repetir datos históricos |
| 48,52-53 | Equipo/fecha, conclusiones personales y evidencia de etapas faltantes | Estudiante y evidencia real |
| 56 | Fusión a main/master sin conflictos | Autorización separada; no se ejecuta aquí |

## 3. Aclarar con el profesor

Los casos 9 y 10 no se encontraron. Confirmar su enunciado y la correspondencia con los ocho apartados manuscritos; no dividirlos para inventar diez. Confirmar el alcance de E08/5000 productos, identidad Root/sin rol y si DELETE de Support debe rechazarse. Las tablas adicionales de la foto requieren definición/confirmación antes de crearse.

## 4. MySQL y respaldos

El error 1419 y OFF siguen sin evidencia de resolución. El administrador debe identificar alan-mysql/bd_test_alan/40517, revisar binlog y permisos, autorizar la solución, respaldar e inspeccionar objetos y crear solo los faltantes. Después se comprueban triggers, vistas y operaciones oficiales autorizadas. No reimportar mysql.sql ni duplicar historial.

La foto exige respaldos completos de ambos motores. Los comandos están preparados en RESPALDOS_PREPARACION.md, pero solo existe un dump MySQL antiguo no comprobado como estado actual. No hay respaldo PostgreSQL de datos verificado ni prueba de restauración. No afirmar que se generaron o son restaurables.

## 5. Git local y remoto

La entrega remota limpia existe: e499ec2. La rama local de igual nombre conserva los originales y otra ascendencia sensible; no enviarla directamente. La organización posterior 54966b9 y las correcciones de esta revisión quedan locales. Aplicar solo sus cambios revisados a la historia limpia antes de cualquier publicación autorizada. No reescribir historia, forzar push ni fusionar a main automáticamente.
