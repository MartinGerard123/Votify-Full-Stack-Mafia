package com.votify.backend;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;

@Component
public class SchemaFixRunner implements ApplicationRunner {

    private static final Logger logger = LoggerFactory.getLogger(SchemaFixRunner.class);
    private final JdbcTemplate jdbcTemplate;

    public SchemaFixRunner(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    @Override
    public void run(ApplicationArguments args) {
        try {
            jdbcTemplate.execute("ALTER TABLE participante_evento DROP CONSTRAINT IF EXISTS participante_evento_rol_check");
            jdbcTemplate.execute("ALTER TABLE participante_evento ADD CONSTRAINT participante_evento_rol_check CHECK (rol IN ('ORGANIZADOR','JURADO','PARTICIPANTE','PUBLICO','ADMINISTRADOR'))");
            logger.info("Verified participante_evento rol constraint and updated allowed values.");
        } catch (Exception e) {
            logger.warn("No pudo actualizar el constraint de participante_evento. Revise manualmente si es necesario.", e);
        }
    }
}
