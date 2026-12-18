package com.example.callwarningadmin;

import android.app.Activity;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.text.InputType;
import android.widget.Button;
import android.widget.CheckBox;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

public class MainActivity extends Activity {
    private static final long REPEAT_MS = 30_000;
    private static final int MAX_REPEATS = 20;

    private final ExecutorService io = Executors.newSingleThreadExecutor();
    private final Handler ui = new Handler(Looper.getMainLooper());
    private Settings settings;
    private EditText message, phrase, teamId, keyId, bundleId, token, p8;
    private CheckBox sandbox;
    private TextView out;
    private Runnable repeater;

    @Override
    protected void onCreate(Bundle b) {
        super.onCreate(b);
        settings = Settings.load(this);
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setPadding(32, 48, 32, 32);

        add(root, label("Warning"));
        message = field(root, "Type your warning...", "", true);
        phrase = field(root, "Phrase he must type", "yes ok i will answer my calls", false);
        add(root, button("1 - Soft reminder", v -> send(1)));
        add(root, button("2 - Loud warning", v -> send(2)));
        add(root, button("3 - EXTREME (repeats every 30 s, up to 20 times)", v -> send(3)));
        add(root, button("Stop repeating", v -> stopRepeating("Stopped.")));
        out = label("");
        add(root, out);

        add(root, label("\nApple settings (saved on this phone only)"));
        teamId = field(root, "Team ID", settings.teamId, false);
        keyId = field(root, "Key ID", settings.keyId, false);
        bundleId = field(root, "Bundle ID", settings.bundleId, false);
        token = field(root, "Friend's device token (he sends it to you)", settings.deviceToken, false);
        p8 = field(root, "Paste the full contents of the .p8 key", settings.p8, true);
        sandbox = new CheckBox(this);
        sandbox.setText("Sandbox (app installed from Xcode). Untick for TestFlight / App Store.");
        sandbox.setChecked(settings.sandbox);
        add(root, sandbox);
        add(root, button("Save settings", v -> { saveSettings(); out.setText("Saved."); }));

        ScrollView sv = new ScrollView(this);
        sv.addView(root);
        setContentView(sv);
    }

    private void saveSettings() {
        settings.teamId = teamId.getText().toString().trim();
        settings.keyId = keyId.getText().toString().trim();
        settings.bundleId = bundleId.getText().toString().trim();
        settings.deviceToken = token.getText().toString().trim();
        settings.p8 = p8.getText().toString().trim();
        settings.sandbox = sandbox.isChecked();
        settings.save(this);
    }

    private void send(int level) {
        saveSettings();
        String msg = message.getText().toString().trim();
        if (msg.isEmpty()) { out.setText("Type a message first."); return; }
        if (!settings.complete()) { out.setText("Fill in all Apple settings below (token must be hex)."); return; }
        stopRepeating(null);
        String id = Apns.newId();
        String ph = phrase.getText().toString().trim();
        Settings snapshot = settings;
        out.setText("Sending...");
        io.execute(() -> {
            String r = Apns.send(snapshot, id, level, msg, ph);
            ui.post(() -> out.setText(r));
        });
        if (level == 3) startRepeating(snapshot, id, msg, ph);
    }

    private void startRepeating(Settings s, String id, String msg, String ph) {
        final int[] count = {0};
        repeater = new Runnable() {
            @Override public void run() {
                if (++count[0] > MAX_REPEATS) { stopRepeating("Stopped after " + MAX_REPEATS + " repeats."); return; }
                io.execute(() -> {
                    String r = Apns.send(s, id, 3, msg, ph);
                    ui.post(() -> out.setText("Repeat " + count[0] + ": " + r));
                });
                ui.postDelayed(this, REPEAT_MS);
            }
        };
        ui.postDelayed(repeater, REPEAT_MS);
    }

    private void stopRepeating(String note) {
        if (repeater != null) ui.removeCallbacks(repeater);
        repeater = null;
        if (note != null) out.setText(note);
    }

    @Override protected void onDestroy() { stopRepeating(null); io.shutdown(); super.onDestroy(); }

    private TextView label(String t) { TextView v = new TextView(this); v.setText(t); return v; }
    private void add(LinearLayout r, android.view.View v) { r.addView(v); }
    private Button button(String t, android.view.View.OnClickListener l) { Button b = new Button(this); b.setText(t); b.setOnClickListener(l); return b; }
    private EditText field(LinearLayout r, String hint, String value, boolean multi) {
        EditText e = new EditText(this);
        e.setHint(hint);
        e.setText(value);
        e.setInputType(multi ? InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE : InputType.TYPE_CLASS_TEXT);
        r.addView(e);
        return e;
    }
}
