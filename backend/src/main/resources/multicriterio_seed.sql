-- ============================================================
-- SCRIPT DE INICIALIZACIÓN - VOTACIÓN MULTICRITERIO
-- ============================================================
-- Las tablas (criterio, votacion_criterio, voto_criterio_detalle)
-- se crean AUTOMÁTICAMENTE al arrancar el backend (ddl-auto=update).
-- Solo necesitas ejecutar este INSERT una vez para los criterios
-- predefinidos que aparecerán en el desplegable.
-- ============================================================

INSERT INTO criterio (nombre, descripcion, valor_min, valor_max, es_predefinido) VALUES
('Originalidad',    'Grado de innovación y novedad de la propuesta',              0, 10, true),
('Diseño',          'Calidad visual, estética y experiencia de usuario',           0, 10, true),
('Usabilidad',      'Facilidad de uso e intuición del sistema o producto',         0, 10, true),
('Viabilidad',      'Posibilidad real y técnica de implementar el proyecto',       0, 10, true),
('Impacto',         'Potencial impacto social, económico o en el sector objetivo', 0, 10, true),
('Presentación',    'Calidad de la exposición oral y comunicación del equipo',     0, 10, true),
('Funcionalidad',   'Grado en que el prototipo o MVP cumple sus objetivos',        0, 10, true),
('Trabajo en equipo','Coordinación, roles y colaboración del equipo',              0, 10, true);
