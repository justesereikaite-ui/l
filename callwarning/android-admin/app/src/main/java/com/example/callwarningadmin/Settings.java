package com.example.callwarningadmin;

import android.content.Context;
import android.content.SharedPreferences;

import org.json.JSONArray;
import org.json.JSONObject;

import java.util.ArrayList;
import java.util.List;

/** The named people you can warn. Each person is a name plus their secret topic word. Stored only on this phone. */
public final class Settings {
    public static final class Person {
        public final String name, topic;
        public Person(String name, String topic) { this.name = name; this.topic = topic; }
    }

    public final List<Person> people = new ArrayList<>();

    /** A usable ntfy topic: letters, digits, _ and -, long enough not to be guessed. */
    public static boolean validTopic(String t) { return t != null && t.matches("[A-Za-z0-9_-]{8,64}"); }

    public static Settings load(Context c) {
        SharedPreferences p = c.getSharedPreferences("cfg", Context.MODE_PRIVATE);
        Settings s = new Settings();
        try {
            JSONArray a = new JSONArray(p.getString("people", "[]"));
            for (int i = 0; i < a.length(); i++) {
                JSONObject o = a.getJSONObject(i);
                s.people.add(new Person(o.getString("name"), o.getString("topic")));
            }
        } catch (Exception ignored) { /* corrupt list: start empty */ }
        return s;
    }

    public void save(Context c) {
        JSONArray a = new JSONArray();
        try {
            for (Person x : people) a.put(new JSONObject().put("name", x.name).put("topic", x.topic));
        } catch (Exception ignored) { }
        c.getSharedPreferences("cfg", Context.MODE_PRIVATE).edit().putString("people", a.toString()).apply();
    }

    public Person find(String name) {
        for (Person x : people) if (x.name.equalsIgnoreCase(name)) return x;
        return null;
    }
}
