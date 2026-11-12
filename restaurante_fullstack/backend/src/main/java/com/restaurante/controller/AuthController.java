package com.restaurante.controller;

import com.restaurante.dto.AuthRequest;
import com.restaurante.dto.AuthResponse;
import com.restaurante.security.JwtTokenProvider;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/auth")
@CrossOrigin(origins = "*")
public class AuthController {

    private final JwtTokenProvider tokenProvider;

    public AuthController(JwtTokenProvider tokenProvider) {
        this.tokenProvider = tokenProvider;
    }

    @PostMapping("/login")
    public ResponseEntity<AuthResponse> login(@RequestBody AuthRequest request) {
        if ("mozo_01".equals(request.getUsername()) && "password123".equals(request.getPassword())) {
            List<String> roles = List.of("ROLE_MOZO");
            String token = tokenProvider.generarToken(request.getUsername(), roles);
            return ResponseEntity.ok(new AuthResponse(token));
        }
        return ResponseEntity.status(401).build();
    }
}
