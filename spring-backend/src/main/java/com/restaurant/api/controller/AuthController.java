package com.restaurant.api.controller;

import com.restaurant.api.model.dto.AuthDto;
import com.restaurant.api.service.AuthService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/auth")
@RequiredArgsConstructor
public class AuthController {

    private final AuthService authService;

    @PostMapping("/register")
    public ResponseEntity<AuthDto.AuthResponse> registerClient(@Valid @RequestBody AuthDto.RegisterRequest req) {
        return ResponseEntity.ok(authService.registerClient(req));
    }

    @PostMapping("/register-admin")
    public ResponseEntity<AuthDto.AuthResponse> registerAdmin(@Valid @RequestBody AuthDto.RegisterAdminRequest req) {
        return ResponseEntity.ok(authService.registerAdmin(req));
    }

    @PostMapping("/login")
    public ResponseEntity<AuthDto.AuthResponse> login(@Valid @RequestBody AuthDto.LoginRequest req) {
        return ResponseEntity.ok(authService.login(req));
    }

    @PostMapping("/guest")
    public ResponseEntity<AuthDto.AuthResponse> guest() {
        return ResponseEntity.ok(authService.loginAsGuest());
    }
}
