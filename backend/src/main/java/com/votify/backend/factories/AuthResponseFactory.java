package com.votify.backend.factories;

import com.votify.backend.models.Usuario;
import com.votify.backend.models.dto.AuthResponse;
import org.springframework.stereotype.Component;
import java.util.HashMap;
import java.util.Map;

@Component
public class AuthResponseFactory {

    public AuthResponse createResponse(Usuario usuario, String token) {
        Map<String, Object> userData = new HashMap<>();
        userData.put("id", usuario.getId());
        userData.put("name", usuario.getNombre());
        userData.put("avatarUrl", usuario.getAvatarUrl()); 

        return new AuthResponse(token, userData);
    }
}