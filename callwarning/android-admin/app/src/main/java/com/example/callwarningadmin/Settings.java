package com.example.callwarningadmin;

import android.content.Context;
import android.content.SharedPreferences;

/** Everything Apple needs. Values are only stored on this phone. */
public final class Settings {
    public String teamId = "", keyId = "", bundleId = "", p8 = "", deviceToken = "";
    public boolean sandbox = true;

    public static Settings load(Context c) {
        SharedPreferences p = c.getSharedPreferences("cfg", Context.MODE_PRIVATE);
        Settings s = new Settings();
        s.teamId = p.getString("teamId", "");
        s.keyId = p.getString("keyId", "");
        s.bundleId = p.getString("bundleId", "");
        s.p8 = p.getString("p8", "");
        s.deviceToken = p.getString("deviceToken", "");
        s.sandbox = p.getBoolean("sandbox", true);
        return s;
    }

    public void save(Context c) {
        c.getSharedPreferences("cfg", Context.MODE_PRIVATE).edit()
                .putString("teamId", teamId).putString("keyId", keyId).putString("bundleId", bundleId)
                .putString("p8", p8).putString("deviceToken", deviceToken).putBoolean("sandbox", sandbox).apply();
    }

    public boolean complete() {
        return !teamId.isEmpty() && !keyId.isEmpty() && !bundleId.isEmpty() && !p8.isEmpty()
                && deviceToken.matches("[0-9a-fA-F]{64,200}");
    }
}
