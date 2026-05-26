package com.votify.backend.observers;

import com.votify.backend.models.Proyecto;

public interface ProyectoSubject {
    void registerObserver(ProyectoObserver o);
    void removeObserver(ProyectoObserver o);
    void notifyObservers(Proyecto proyecto);
}
