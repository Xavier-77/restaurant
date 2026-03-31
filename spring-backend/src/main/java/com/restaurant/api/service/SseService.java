package com.restaurant.api.service;

import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.web.servlet.mvc.method.annotation.SseEmitter;

import java.io.IOException;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.CopyOnWriteArrayList;

@Service
@Slf4j
public class SseService {

    // Map: restaurantId -> list of SSE emitters (one per dashboard tab)
    private final Map<String, List<SseEmitter>> emitters = new ConcurrentHashMap<>();

    // Map: userId -> list of SSE emitters (one per mobile device)
    private final Map<String, List<SseEmitter>> userEmitters = new ConcurrentHashMap<>();

    public SseEmitter subscribe(String restaurantId) {
        SseEmitter emitter = new SseEmitter(0L); // no timeout

        emitters.computeIfAbsent(restaurantId, k -> new CopyOnWriteArrayList<>()).add(emitter);

        emitter.onCompletion(() -> removeEmitter(restaurantId, emitter));
        emitter.onTimeout(() -> removeEmitter(restaurantId, emitter));
        emitter.onError(e -> removeEmitter(restaurantId, emitter));

        // Send initial heartbeat
        try {
            emitter.send(SseEmitter.event().name("connected").data("ok"));
        } catch (IOException e) {
            removeEmitter(restaurantId, emitter);
        }

        return emitter;
    }

    public SseEmitter subscribeUser(String userId) {
        SseEmitter emitter = new SseEmitter(0L); // no timeout

        userEmitters.computeIfAbsent(userId, k -> new CopyOnWriteArrayList<>()).add(emitter);

        emitter.onCompletion(() -> removeUserEmitter(userId, emitter));
        emitter.onTimeout(() -> removeUserEmitter(userId, emitter));
        emitter.onError(e -> removeUserEmitter(userId, emitter));

        // Send initial heartbeat
        try {
            emitter.send(SseEmitter.event().name("connected").data("ok"));
        } catch (IOException e) {
            removeUserEmitter(userId, emitter);
        }

        return emitter;
    }

    public void broadcast(String restaurantId, String eventType, String data) {
        List<SseEmitter> restaurantEmitters = emitters.get(restaurantId);
        if (restaurantEmitters == null || restaurantEmitters.isEmpty())
            return;

        List<SseEmitter> dead = new CopyOnWriteArrayList<>();

        for (SseEmitter emitter : restaurantEmitters) {
            try {
                emitter.send(SseEmitter.event()
                        .name(eventType)
                        .data(data));
            } catch (IOException e) {
                dead.add(emitter);
            }
        }
        restaurantEmitters.removeAll(dead);
    }

    public void sendToUser(String userId, String eventType, String data) {
        List<SseEmitter> targetEmitters = userEmitters.get(userId);
        if (targetEmitters == null || targetEmitters.isEmpty())
            return;

        List<SseEmitter> dead = new CopyOnWriteArrayList<>();

        for (SseEmitter emitter : targetEmitters) {
            try {
                emitter.send(SseEmitter.event()
                        .name(eventType)
                        .data(data));
            } catch (IOException e) {
                dead.add(emitter);
            }
        }
        targetEmitters.removeAll(dead);
    }

    private void removeEmitter(String restaurantId, SseEmitter emitter) {
        List<SseEmitter> list = emitters.get(restaurantId);
        if (list != null) {
            list.remove(emitter);
        }
    }

    private void removeUserEmitter(String userId, SseEmitter emitter) {
        List<SseEmitter> list = userEmitters.get(userId);
        if (list != null) {
            list.remove(emitter);
        }
    }
}
