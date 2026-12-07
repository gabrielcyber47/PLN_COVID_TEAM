package br.edu.plncovid.controller;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.client.ResourceAccessException;
import org.springframework.web.client.RestClientResponseException;
import org.springframework.web.client.RestClient;

import java.util.Map;

@RestController
@RequestMapping("/api/nlp")
public class NlpProxyController {

    private final RestClient restClient;

    public NlpProxyController(@Value("${app.nlp.service-url}") String nlpServiceUrl) {
        this.restClient = RestClient.builder().baseUrl(nlpServiceUrl).build();
    }

    @PostMapping("/{operation}")
    public ResponseEntity<String> proxyAnalyze(
            @PathVariable String operation,
            @RequestBody Map<String, Object> payload) {
        try {
            String response = restClient.post()
                    .uri("/analyze/{op}", operation)
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(payload)
                    .retrieve()
                    .body(String.class);
            return ResponseEntity.ok()
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(response);
        } catch (RestClientResponseException exception) {
            return ResponseEntity.status(exception.getStatusCode())
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(exception.getResponseBodyAsString());
        } catch (ResourceAccessException exception) {
            return ResponseEntity.status(503)
                    .contentType(MediaType.APPLICATION_JSON)
                    .body("{\"error\":\"Serviço de PLN indisponível. Confira se o serviço está ativo e se NLP_SERVICE_URL aponta para a URL correta.\"}");
        }
    }
}
