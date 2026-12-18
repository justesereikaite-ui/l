package com.example.callwarningadmin;

import java.io.IOException;

import okhttp3.MediaType;
import okhttp3.OkHttpClient;
import okhttp3.Request;
import okhttp3.RequestBody;
import okhttp3.Response;

/** Sends a warning through the free ntfy.sh relay. No keys, no device IDs: the topic word is the only address. */
public final class Ntfy {
    private static final OkHttpClient HTTP = new OkHttpClient();
    private static final MediaType TEXT = MediaType.get("text/plain; charset=utf-8");
    private static final String[] TITLES = {"", "Reminder", "Warning", "FINAL WARNING"};
    private static final String[] PRIORITY = {"", "default", "high", "urgent"};

    /** Returns "OK" or a short error. Call from a background thread. */
    public static String send(String topic, int level, String message) {
        try {
            Request req = new Request.Builder()
                    .url("https://ntfy.sh/" + topic)
                    .header("Title", TITLES[level])
                    .header("Priority", PRIORITY[level])
                    .header("Tags", level == 3 ? "rotating_light" : "warning")
                    .post(RequestBody.create(message, TEXT))
                    .build();
            try (Response r = HTTP.newCall(req).execute()) {
                return r.isSuccessful() ? "OK" : "Relay said " + r.code();
            }
        } catch (IOException e) {
            return "Error: " + e.getMessage();
        }
    }
}
