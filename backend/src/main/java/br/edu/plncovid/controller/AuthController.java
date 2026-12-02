package br.edu.plncovid.controller;

import br.edu.plncovid.domain.Role;
import br.edu.plncovid.domain.User;
import br.edu.plncovid.repository.UserRepository;
import br.edu.plncovid.security.JwtService;
import io.jsonwebtoken.Claims;
import jakarta.servlet.http.Cookie;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseCookie;
import org.springframework.http.ResponseEntity;
import org.springframework.util.LinkedMultiValueMap;
import org.springframework.util.MultiValueMap;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.client.RestClient;
import org.springframework.web.util.UriComponentsBuilder;

import java.io.IOException;
import java.security.SecureRandom;
import java.time.Duration;
import java.time.LocalDateTime;
import java.util.Base64;
import java.util.Map;

@RestController
@RequestMapping("/api/auth")
public class AuthController {

    private static final String STATE_COOKIE = "oauth_state";
    private static final String SESSION_COOKIE = "pln_session";

    private final UserRepository userRepository;
    private final JwtService jwtService;
    private final String googleClientId;
    private final String googleClientSecret;
    private final String redirectUri;
    private final String frontendUrl;
    private final boolean sessionCookieSecure;
    private final long sessionCookieMaxAgeSeconds;
    private final SecureRandom secureRandom = new SecureRandom();
    private final RestClient restClient = RestClient.create();

    public AuthController(
            UserRepository userRepository,
            JwtService jwtService,
            @Value("${app.google.client-id:}") String googleClientId,
            @Value("${app.google.client-secret:}") String googleClientSecret,
            @Value("${app.google.redirect-uri:http://localhost:8080/api/auth/google/callback}") String redirectUri,
            @Value("${app.google.frontend-url:http://localhost:3000}") String frontendUrl,
            @Value("${app.session-cookie.secure:false}") boolean sessionCookieSecure,
            @Value("${app.session-cookie.max-age-seconds:2592000}") long sessionCookieMaxAgeSeconds) {
        this.userRepository = userRepository;
        this.jwtService = jwtService;
        this.googleClientId = googleClientId;
        this.googleClientSecret = googleClientSecret;
        this.redirectUri = redirectUri;
        this.frontendUrl = frontendUrl;
        this.sessionCookieSecure = sessionCookieSecure;
        this.sessionCookieMaxAgeSeconds = sessionCookieMaxAgeSeconds;
    }

    @GetMapping("/google/login")
    public void googleLogin(HttpServletResponse response) throws IOException {
        if (googleClientId.isBlank() || googleClientSecret.isBlank()) {
            response.sendRedirect(frontendUrl + "/login?error=oauth_not_configured");
            return;
        }

        byte[] bytes = new byte[32];
        secureRandom.nextBytes(bytes);
        String state = Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);

        ResponseCookie stateCookie = ResponseCookie.from(STATE_COOKIE, state)
                .httpOnly(true)
                .secure(sessionCookieSecure)
                .sameSite("Lax")
                .path("/")
                .maxAge(300)
                .build();
        response.addHeader(HttpHeaders.SET_COOKIE, stateCookie.toString());

        String authUrl = UriComponentsBuilder
                .fromUriString("https://accounts.google.com/o/oauth2/v2/auth")
                .queryParam("client_id", googleClientId)
                .queryParam("redirect_uri", redirectUri)
                .queryParam("response_type", "code")
                .queryParam("scope", "openid email profile")
                .queryParam("state", state)
                .queryParam("prompt", "select_account")
                .build()
                .toUriString();

        response.sendRedirect(authUrl);
    }

    @GetMapping("/google/callback")
    @SuppressWarnings("unchecked")
    public void googleCallback(
            @RequestParam(required = false) String code,
            @RequestParam(required = false) String state,
            @RequestParam(required = false) String error,
            HttpServletRequest request,
            HttpServletResponse response) throws IOException {

        if (error != null) {
            response.sendRedirect(frontendUrl + "/login?error=access_denied");
            return;
        }

        String expectedState = extractCookie(request, STATE_COOKIE);
        clearCookie(response, STATE_COOKIE);

        if (code == null || state == null || expectedState == null || !state.equals(expectedState)) {
            response.sendRedirect(frontendUrl + "/login?error=invalid_state");
            return;
        }

        try {
            MultiValueMap<String, String> form = new LinkedMultiValueMap<>();
            form.add("code", code);
            form.add("client_id", googleClientId);
            form.add("client_secret", googleClientSecret);
            form.add("redirect_uri", redirectUri);
            form.add("grant_type", "authorization_code");

            Map<String, Object> tokenResponse = restClient.post()
                    .uri("https://oauth2.googleapis.com/token")
                    .contentType(MediaType.APPLICATION_FORM_URLENCODED)
                    .body(form)
                    .retrieve()
                    .body(Map.class);

            if (tokenResponse == null || tokenResponse.get("access_token") == null) {
                response.sendRedirect(frontendUrl + "/login?error=token_exchange_failed");
                return;
            }

            String accessToken = tokenResponse.get("access_token").toString();
            Map<String, Object> userInfo = restClient.get()
                    .uri("https://openidconnect.googleapis.com/v1/userinfo")
                    .header(HttpHeaders.AUTHORIZATION, "Bearer " + accessToken)
                    .retrieve()
                    .body(Map.class);

            if (userInfo == null || !Boolean.TRUE.equals(userInfo.get("email_verified"))) {
                response.sendRedirect(frontendUrl + "/login?error=email_not_verified");
                return;
            }

            String sub = userInfo.get("sub").toString();
            String email = userInfo.get("email").toString().toLowerCase().trim();
            String name = userInfo.getOrDefault("name", email.split("@")[0]).toString();
            String picture = userInfo.get("picture") != null ? userInfo.get("picture").toString() : null;

            User user = userRepository.findByGoogleSub(sub)
                    .or(() -> userRepository.findByEmail(email))
                    .orElseGet(User::new);

            user.setGoogleSub(sub);
            user.setEmail(email);
            user.setName(name);
            user.setPictureUrl(picture);
            user.setEmailVerified(true);
            if (user.getRole() == null) {
                user.setRole(Role.STUDENT);
            }
            user.setUpdatedAt(LocalDateTime.now());
            userRepository.save(user);

            String jwt = jwtService.generateToken(user.getEmail(), user.getRole().name());
            ResponseCookie sessionCookie = ResponseCookie.from(SESSION_COOKIE, jwt)
                    .httpOnly(true)
                    .secure(sessionCookieSecure)
                    .sameSite("Lax")
                    .path("/")
                    .maxAge(Duration.ofSeconds(sessionCookieMaxAgeSeconds))
                    .build();
            response.addHeader(HttpHeaders.SET_COOKIE, sessionCookie.toString());

            response.sendRedirect(frontendUrl + "/dashboard");
        } catch (Exception ex) {
            response.sendRedirect(frontendUrl + "/login?error=google_auth_failed");
        }
    }

    @GetMapping("/me")
    public ResponseEntity<?> me(HttpServletRequest request) {
        String token = extractCookie(request, SESSION_COOKIE);
        if (token == null) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED).body(Map.of("error", "Não autenticado."));
        }
        try {
            Claims claims = jwtService.parseToken(token);
            String email = claims.getSubject();
            return userRepository.findByEmail(email)
                    .<ResponseEntity<?>>map(u -> ResponseEntity.ok(Map.of(
                            "name", u.getName(),
                            "email", u.getEmail(),
                            "role", u.getRole().name(),
                            "pictureUrl", u.getPictureUrl() != null ? u.getPictureUrl() : "",
                            "xp", u.getXp(),
                            "level", u.getLevel(),
                            "rankingOptOut", u.isRankingOptOut()
                    )))
                    .orElseGet(() -> ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                            .body(Map.of("error", "Usuário não encontrado.")));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED).body(Map.of("error", "Sessão inválida."));
        }
    }

    @PostMapping("/logout")
    public ResponseEntity<?> logout(HttpServletResponse response) {
        clearCookie(response, SESSION_COOKIE);
        return ResponseEntity.ok(Map.of("status", "logged_out"));
    }

    private String extractCookie(HttpServletRequest request, String name) {
        if (request.getCookies() == null) return null;
        for (Cookie c : request.getCookies()) {
            if (name.equals(c.getName())) return c.getValue();
        }
        return null;
    }

    private void clearCookie(HttpServletResponse response, String name) {
        ResponseCookie cookie = ResponseCookie.from(name, "")
                .httpOnly(true)
                .secure(sessionCookieSecure)
                .sameSite("Lax")
                .path("/")
                .maxAge(0)
                .build();
        response.addHeader(HttpHeaders.SET_COOKIE, cookie.toString());
    }
}
