package com.votify.backend.models.dto;

import java.util.Map;

public class AuthResponse {

    private String token;
    private Map<String, Object> user;



    // --- CONSTRUCTORES ---

    public AuthResponse(String token, Map<String, Object> user) {
        this.token = token;
        this.user = user;
    }



    // --- GETTERS ---
    
    public String getToken() { return token; }
    
    public Map<String, Object> getUser() { return user; }
}