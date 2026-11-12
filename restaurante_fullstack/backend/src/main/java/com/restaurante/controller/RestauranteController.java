package com.restaurante.controller;

import com.restaurante.dto.PedidoRequestDTO;
import com.restaurante.service.RestauranteService;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

@RestController
@RequestMapping("/api/restaurante")
@CrossOrigin(origins = "*")
public class RestauranteController {

    private final RestauranteService restauranteService;

    public RestauranteController(RestauranteService restauranteService) {
        this.restauranteService = restauranteService;
    }

    @PostMapping("/pedidos")
    @PreAuthorize("hasRole('MOZO') or hasRole('ADMIN')")
    public ResponseEntity<Map<String, Object>> crearPedido(
            @RequestBody PedidoRequestDTO request, 
            Authentication authentication
    ) {
        String mozoCodigoAutenticado = authentication.getName();
        Map<String, Object> resultado = restauranteService.registrarPedidoConMozo(request, mozoCodigoAutenticado);
        
        Integer codigo = (Integer) resultado.get("codigoRespuesta");
        if (codigo != null && codigo == 0) {
            return ResponseEntity.ok(resultado);
        } else {
            return ResponseEntity.badRequest().body(resultado);
        }
    }
}
