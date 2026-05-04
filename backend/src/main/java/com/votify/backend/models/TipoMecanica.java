package com.votify.backend.models;

public enum TipoMecanica {
    ESTANDAR,       // Puntuación individual 1-10
    REPARTO,        // Reparto de puntos (ej. 100 puntos a repartir)
    RANKING,        // Top 3
    MULTICRITERIO   // Promedio ponderado por criterios configurables
}
