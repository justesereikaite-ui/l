package com.example.callwarningadmin;

import android.content.Context;
import android.content.SharedPreferences;

import org.json.JSONArray;
import org.json.JSONObject;

import java.util.ArrayList;
import java.util.List;

/** Apple credentials plus the named people you can warn. Stored only on this phone. */
public final class Settings {
    public static final class Person {
        public final String name, token;
        public Person(String name, String token) { this.name = name; this.token = token; }
    }

    public String teamId = "", keyId = "", bundleId = "", p8 = "";
    public boolean sandbox = true;
    public final List<Person> people = new ArrayList<>();

    public static boolean validToken(String t) { return t.matches("[0-9a-fA-F]{64,200}"); }

    public static Settings load(Context c) {
        SharedPreferences p = c.getSharedPreferences("cfg", Context.MODE_PRIVATE);
        Settings s = new Settings();
        s.teamId = p.getString("teamId", "");
        s.keyId = p.getString("keyId", "");
        s.bundleId = p.getString("bundleId", "");
        s.p8 = p.getString("p8", "");
        s.sandbox = p.getBoolean("sandbox", true);
        try {
            JSONArray a = new JSONArray(p.getString("people", "[]"));
            for (int i = 0; i < a.length(); i++) {
                JSONObject o = a.getJSONObject(i);
                s.people.add(new Person(o.getString("name"), o.getString("token")));
            }
        } catch (Exception ignored) { /* corrupt list: start empty */ }
        return s;
    }

    public void save(Context c) {
        JSONArray a = new JSONArray();
        try {
            for (Person x : people) a.put(new JSONObject().put("name", x.name).put("token", x.token));
        } catch (Exception ignored) { }
        c.getSharedPreferences("cfg", Context.MODE_PRIVATE).edit()
                .putString("teamId", teamId).putString("keyId", keyId).putString("bundleId", bundleId)
                .putString("p8", p8).putBoolean("sandbox", sandbox).putString("people", a.toString()).apply();
    }

    public boolean appleComplete() {
        return !teamId.isEmpty() && !keyId.isEmpty() && !bundleId.isEmpty() && !p8.isEmpty();
    }

    public Person find(String name) {
        for (Person x : people) if (x.name.equalsIgnoreCase(name)) return x;
        return null;
    }
}
