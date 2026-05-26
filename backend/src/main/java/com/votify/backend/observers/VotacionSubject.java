package com.votify.backend.observers;

import com.votify.backend.models.Votacion;

public interface VotacionSubject {
    void registerObserver(VotacionObserver o);
    void removeObserver(VotacionObserver o);
    void notifyObservers(Votacion votacion, String estadoAnterior, String estadoNuevo);
}
