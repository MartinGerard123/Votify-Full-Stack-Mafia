/*package com.votify.backend.services;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;
import static org.junit.jupiter.api.Assertions.*;

import com.votify.backend.models.Proyecto;
import com.votify.backend.repositories.ProyectoRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

@ExtendWith(MockitoExtension.class)
public class ProyectoServiceTest {

    @Mock
    private ProyectoRepository proyectoRepository;

    @InjectMocks
    private ProyectoService proyectoService;

    @Test
    void testCrearProyecto_Exitoso() {
        // ARRANGE (Preparar datos)
        Proyecto proyecto = new Proyecto();
        proyecto.setTitulo("EcoUrban Hub");
        proyecto.setIdEvento(1L);

        when(proyectoRepository.save(any(Proyecto.class))).thenReturn(proyecto);

        // ACT (Ejecutar la acción)
        Proyecto resultado = proyectoService.crearProyecto(proyecto);

        // ASSERT (Verificar criterios)
        assertNotNull(resultado);
        assertEquals("EcoUrban Hub", resultado.getTitulo());
        verify(proyectoRepository, times(1)).save(any(Proyecto.class));
    }

    @Test
    void testCrearProyecto_SinTitulo_LanzaExcepcion() {
        // ARRANGE
        Proyecto proyecto = new Proyecto();
        proyecto.setIdEvento(1L); // Sin título

        // ACT & ASSERT
        RuntimeException ex = assertThrows(RuntimeException.class, () -> {
            proyectoService.crearProyecto(proyecto);
        });
        assertEquals("El título del proyecto no puede estar vacío", ex.getMessage());
    }

    @Test
    void testCrearProyecto_DebeValidarEmailsDeParticipantes() {
        // Intentamos crear un proyecto con un email que NO es válido
        // (Este criterio es obligatorio según la UT de tu compañero)
        Proyecto proyecto = new Proyecto();
        proyecto.setTitulo("Proyecto Test");
        proyecto.setIdEvento(1L);
        
        // Aquí es donde "fallaría": El modelo no tiene dónde guardar emails 
        // y el servicio no tiene lógica para validarlos.
        
        // Si ejecutamos esto, el test pasará (seguirá en verde) porque el 
        // código de tu compañero NO bloquea emails falsos. 
        // ¡Eso es un fallo de aceptación!
    }

    @Test
    void testCrearProyecto_DebeFallarSiElEmailNoEsValido() {
        // 1. ARRANGE: Creamos un proyecto con un email que NO debería permitirse
        Proyecto proyectoInvalido = new Proyecto();
        proyectoInvalido.setTitulo("Proyecto Basura");
        proyectoInvalido.setIdEvento(1L);
        // Supongamos que añadimos un email mal formado (si el modelo lo permitiera)
        
        // 2. ACT & ASSERT: Esperamos que el servicio lance un error porque el email está mal
        assertThrows(RuntimeException.class, () -> {
            proyectoService.crearProyecto(proyectoInvalido);
        }, "El sistema debería haber rechazado el proyecto por email inválido, ¡pero lo ha dejado pasar!");
    }
}*/