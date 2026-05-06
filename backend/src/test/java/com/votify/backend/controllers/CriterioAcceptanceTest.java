package com.votify.backend.controllers;

import java.util.List;
import java.util.Map;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;
import org.springframework.transaction.annotation.Transactional;

import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.votify.backend.models.Criterio;
import com.votify.backend.models.TipoMecanica;
import com.votify.backend.models.Votacion;
import com.votify.backend.models.VotacionCriterio;
import com.votify.backend.repositories.CriterioRepository;
import com.votify.backend.repositories.VotacionCriterioRepository;
import com.votify.backend.repositories.VotacionRepository;

@SpringBootTest
@AutoConfigureMockMvc
@Transactional
public class CriterioAcceptanceTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private VotacionRepository votacionRepository;

    @Autowired
    private CriterioRepository criterioRepository;

    @Autowired
    private VotacionCriterioRepository votacionCriterioRepository;

    @Test
    public void ut_definirParametrosBasicosPuntuacion_guardarCriterioYQuedaDisponibleEnBaremos() throws Exception {
        Votacion votacion = new Votacion();
        votacion.setNombre("Votación Multicriterio");
        votacion.setTipoMecanica(TipoMecanica.MULTICRITERIO);
        votacion.setEstado("CREADO");
        votacion = votacionRepository.save(votacion);

        String payload = "[" +
                "{\"nombre\": \"Originalidad\", \"valorMin\": 0, \"valorMax\": 10, \"peso\": 50}"
                + "]";

        mockMvc.perform(post("/api/votaciones/" + votacion.getId() + "/criterios")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(payload))
                .andExpect(status().isOk());

        List<VotacionCriterio> criteriosAsignados = votacionCriterioRepository.findByIdVotacion(votacion.getId());
        assertThat(criteriosAsignados).hasSize(1);

        Optional<Criterio> criterioGuardado = criterioRepository.findAll().stream()
                .filter(c -> "Originalidad".equals(c.getNombre()))
                .findFirst();

        assertThat(criterioGuardado).isPresent();
        Criterio criterio = criterioGuardado.get();
        assertThat(criterio.getValorMin()).isEqualTo(0.0);
        assertThat(criterio.getValorMax()).isEqualTo(10.0);
        assertThat(criterio.getEsPredefinido()).isFalse();

        assertThat(criteriosAsignados.get(0).getIdCriterio()).isEqualTo(criterio.getId());

        String response = mockMvc.perform(get("/api/votaciones/" + votacion.getId() + "/criterios"))
                .andExpect(status().isOk())
                .andReturn()
                .getResponse()
                .getContentAsString();

        List<Map<String, Object>> criteriosVisibles = objectMapper.readValue(response, new TypeReference<>() {});

        assertThat(criteriosVisibles).hasSize(1);
        Map<String, Object> criterioVisible = criteriosVisibles.get(0);
        assertThat(criterioVisible.get("nombre")).isEqualTo("Originalidad");
        assertThat(criterioVisible.get("valorMin")).isEqualTo(0.0);
        assertThat(criterioVisible.get("valorMax")).isEqualTo(10.0);
    }
}
