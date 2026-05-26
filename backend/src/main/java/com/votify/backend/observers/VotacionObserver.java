package com.votify.backend.observers;

import com.votify.backend.models.Votacion;

public interface VotacionObserver {
    void onCambioEstado(Votacion votacion, String estadoAnterior, String estadoNuevo);
}
