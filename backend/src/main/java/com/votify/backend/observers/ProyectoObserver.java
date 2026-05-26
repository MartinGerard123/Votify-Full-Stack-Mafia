package com.votify.backend.observers;

import com.votify.backend.models.Proyecto;

public interface ProyectoObserver {
    void onProyectoAprobado(Proyecto proyecto);
}
