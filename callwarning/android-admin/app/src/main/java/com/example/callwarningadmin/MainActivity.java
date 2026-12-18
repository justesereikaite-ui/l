package com.example.callwarningadmin;

import android.app.Activity;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.text.InputType;
import android.view.View;
import android.widget.ArrayAdapter;
import android.widget.Button;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.Spinner;
import android.widget.TextView;

import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

public class MainActivity extends Activity {
    private static final String ADMIN_CODE = "loliwin";
    private static final long REPEAT_MS = 30_000;
    private static final int MAX_REPEATS = 20;

    private final ExecutorService io = Executors.newSingleThreadExecutor();
    private final Handler ui = new Handler(Looper.getMainLooper());
    private Settings settings;
    private Spinner who;
    private EditText message, newName, newTopic;
    private TextView out;
    private Runnable repeater;

    @Override
    protected void onCreate(Bundle b) {
        super.onCreate(b);
        settings = Settings.load(this);
        showLock(null);
    }

    private void showLock(String error) {
        LinearLayout root = column();
        root.addView(label("Admin code"));
        EditText code = new EditText(this);
        code.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_PASSWORD);
        root.addView(code);
        TextView err = label(error == null ? "" : error);
        root.addView(button("Enter", v -> {
            if (ADMIN_CODE.equals(code.getText().toString().trim())) showPanel();
            else { err.setText("Wrong code"); code.setText(""); }
        }));
        root.addView(err);
        setContentView(scroll(root));
    }

    private void showPanel() {
        LinearLayout root = column();
        root.addView(label("Warn who?"));
        who = new Spinner(this);
        root.addView(who);
        refreshPeople(null);

        message = field(root, "Type your warning...", "", true);
        root.addView(button("1 - Soft reminder", v -> send(1)));
        root.addView(button("2 - Loud warning", v -> send(2)));
        root.addView(button("3 - EXTREME (repeats every 30 s, up to 20 times)", v -> send(3)));
        root.addView(button("Stop repeating", v -> stopRepeating("Stopped.")));
        out = label("");
        root.addView(out);

        root.addView(label("\nAdd a person"));
        newName = field(root, "Name", "", false);
        newTopic = field(root, "His secret word (same one he types in his app)", "", false);
        root.addView(button("Add person", v -> addPerson()));
        root.addView(button("Remove selected person", v -> removePerson()));
        setContentView(scroll(root));
    }

    private void refreshPeople(String select) {
        List<String> names = new ArrayList<>();
        for (Settings.Person p : settings.people) names.add(p.name);
        if (names.isEmpty()) names.add("(nobody added yet)");
        who.setAdapter(new ArrayAdapter<>(this, android.R.layout.simple_spinner_dropdown_item, names));
        if (select != null) who.setSelection(Math.max(0, names.indexOf(select)));
    }

    private void addPerson() {
        String name = newName.getText().toString().trim();
        String topic = newTopic.getText().toString().trim();
        if (name.isEmpty()) { out.setText("Type a name."); return; }
        if (!Settings.validTopic(topic)) { out.setText("Secret word: 8-64 letters/digits, no spaces."); return; }
        if (settings.find(name) != null) { out.setText("That name already exists."); return; }
        settings.people.add(new Settings.Person(name, topic));
        settings.save(this);
        newName.setText(""); newTopic.setText("");
        refreshPeople(name);
        out.setText("Added " + name + ".");
    }

    private void removePerson() {
        Settings.Person p = selected();
        if (p == null) { out.setText("Nobody selected."); return; }
        settings.people.remove(p);
        settings.save(this);
        refreshPeople(null);
        out.setText("Removed " + p.name + ".");
    }

    private Settings.Person selected() {
        int i = who.getSelectedItemPosition();
        return (i >= 0 && i < settings.people.size()) ? settings.people.get(i) : null;
    }

    private void send(int level) {
        Settings.Person target = selected();
        String msg = message.getText().toString().trim();
        if (target == null) { out.setText("Add and select a person first."); return; }
        if (msg.isEmpty()) { out.setText("Type a message first."); return; }
        stopRepeating(null);
        out.setText("Sending to " + target.name + "...");
        io.execute(() -> {
            String r = Ntfy.send(target.topic, level, msg);
            ui.post(() -> out.setText(target.name + ": " + r));
        });
        if (level == 3) startRepeating(target, msg);
    }

    private void startRepeating(Settings.Person target, String msg) {
        final int[] count = {0};
        repeater = new Runnable() {
            @Override public void run() {
                if (++count[0] > MAX_REPEATS) { stopRepeating("Stopped after " + MAX_REPEATS + " repeats."); return; }
                io.execute(() -> {
                    String r = Ntfy.send(target.topic, 3, msg);
                    ui.post(() -> out.setText(target.name + " repeat " + count[0] + ": " + r));
                });
                ui.postDelayed(this, REPEAT_MS);
            }
        };
        ui.postDelayed(repeater, REPEAT_MS);
    }

    private void stopRepeating(String note) {
        if (repeater != null) ui.removeCallbacks(repeater);
        repeater = null;
        if (note != null && out != null) out.setText(note);
    }

    @Override protected void onDestroy() { stopRepeating(null); io.shutdown(); super.onDestroy(); }

    private LinearLayout column() {
        LinearLayout r = new LinearLayout(this);
        r.setOrientation(LinearLayout.VERTICAL);
        r.setPadding(32, 48, 32, 32);
        return r;
    }
    private ScrollView scroll(View v) { ScrollView s = new ScrollView(this); s.addView(v); return s; }
    private TextView label(String t) { TextView v = new TextView(this); v.setText(t); return v; }
    private Button button(String t, View.OnClickListener l) { Button b = new Button(this); b.setText(t); b.setOnClickListener(l); return b; }
    private EditText field(LinearLayout r, String hint, String value, boolean multi) {
        EditText e = new EditText(this);
        e.setHint(hint);
        e.setText(value);
        e.setInputType(multi ? InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE : InputType.TYPE_CLASS_TEXT);
        r.addView(e);
        return e;
    }
}
