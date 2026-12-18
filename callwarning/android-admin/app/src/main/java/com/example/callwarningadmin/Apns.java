package com.example.callwarningadmin;

import org.json.JSONObject;

import java.security.PrivateKey;
import java.util.UUID;

import okhttp3.MediaType;
import okhttp3.OkHttpClient;
import okhttp3.Request;
import okhttp3.RequestBody;
import okhttp3.Response;

/** Sends one warning straight to Apple's push service. Call from a background thread. */
public final class Apns {
    private static final OkHttpClient HTTP = new OkHttpClient();
    private static final String[] TITLES = {"", "Reminder", "Warning", "FINAL WARNING"};

    public static String payload(String id, int level, String message, String phrase) throws Exception {
        JSONObject alert = new JSONObject().put("title", TITLES[level]).put("body", message);
        JSONObject aps = new JSONObject().put("alert", alert).put("sound", "default")
                .put("thread-id", "callwarning")
                .put("interruption-level", level == 1 ? "active" : "time-sensitive");
        return new JSONObject().put("aps", aps).put("id", id).put("level", level)
                .put("phrase", level == 3 ? phrase : "").toString();
    }

    /** Returns "OK" or a short error text. */
    public static String send(Settings s, String token, String id, int level, String message, String phrase) {
        try {
            PrivateKey key = ApnsJwt.parseP8(s.p8);
            String jwt = ApnsJwt.create(key, s.keyId, s.teamId, System.currentTimeMillis() / 1000);
            String host = s.sandbox ? "https://api.sandbox.push.apple.com" : "https://api.push.apple.com";
            Request req = new Request.Builder()
                    .url(host + "/3/device/" + token)
                    .header("authorization", "bearer " + jwt)
                    .header("apns-topic", s.bundleId)
                    .header("apns-push-type", "alert")
                    .header("apns-priority", "10")
                    .header("apns-collapse-id", id)
                    .post(RequestBody.create(payload(id, level, message, phrase), MediaType.get("application/json")))
                    .build();
            try (Response r = HTTP.newCall(req).execute()) {
                String body = r.body() != null ? r.body().string() : "";
                return r.code() == 200 ? "OK" : "Apple said " + r.code() + " " + body;
            }
        } catch (Exception e) {
            return "Error: " + e.getMessage();
        }
    }

    public static String newId() { return UUID.randomUUID().toString(); }
}
