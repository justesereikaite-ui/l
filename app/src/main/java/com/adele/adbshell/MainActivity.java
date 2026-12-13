package com.adele.adbshell;

import android.Manifest;
import android.app.Activity;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.IntentFilter;
import android.content.pm.PackageManager;
import android.os.Build;
import android.content.Intent;
import android.content.SharedPreferences;
import android.graphics.Typeface;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.provider.Settings;
import android.text.InputType;
import android.view.KeyEvent;
import android.view.View;
import android.view.inputmethod.EditorInfo;
import android.widget.Button;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

public class MainActivity extends Activity {
    private final ExecutorService worker = Executors.newSingleThreadExecutor();
    private final Handler ui = new Handler(Looper.getMainLooper());
    private final List<String> history = new ArrayList<>();
    private int historyPos = 0;

    private SharedPreferences prefs;
    private TextView status, output;
    private ScrollView outputScroll;
    private EditText pairPort, pairCode, connectPort, cmdInput;
    private LinearLayout pairPanel;

    @Override
    protected void onCreate(Bundle b) {
        super.onCreate(b);
        prefs = getSharedPreferences("adbshell", MODE_PRIVATE);
        setContentView(buildUi());
        registerReceiver(pairedReceiver, new IntentFilter(PairingService.ACTION_PAIRED), RECEIVER_NOT_EXPORTED);
        String lastErr = prefs.getString("last_error", null);
        if (lastErr != null) { print("Last pairing error: " + lastErr + "\n"); prefs.edit().remove("last_error").apply(); }
        if (prefs.getBoolean("paired", false)) connect();
        else print("Not paired yet.\n1) Tap 'Pair via notification'\n" +
                "2) Settings > Developer options > Wireless debugging: ON\n" +
                "3) Tap 'Pair device with pairing code'\n" +
                "4) Pull down the notification, tap 'Enter code', type the 6 digits.\n" +
                "(Or enter port + code manually below and tap Pair.)\n");
    }

    private final BroadcastReceiver pairedReceiver = new BroadcastReceiver() {
        @Override public void onReceive(Context c, Intent i) { print("Paired via notification. Connecting…\n"); connect(); }
    };

    @Override
    protected void onDestroy() {
        unregisterReceiver(pairedReceiver);
        super.onDestroy();
    }

    private void startNotificationPairing() {
        if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
            requestPermissions(new String[]{Manifest.permission.POST_NOTIFICATIONS}, 1);
            return;
        }
        PairingService.start(this);
        print("Pairing notification posted. Open Wireless debugging → Pair device with pairing code.\n");
        startActivity(new Intent(Settings.ACTION_APPLICATION_DEVELOPMENT_SETTINGS));
    }

    @Override
    public void onRequestPermissionsResult(int rc, String[] p, int[] r) {
        if (rc == 1 && r.length > 0 && r[0] == PackageManager.PERMISSION_GRANTED) startNotificationPairing();
        else if (rc == 1) print("Notification permission denied; use manual pairing.\n");
    }

    private View buildUi() {
        int pad = dp(10);
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setPadding(pad, pad, pad, pad);

        status = new TextView(this);
        status.setText("Disconnected");
        status.setTextSize(16);
        root.addView(status);

        pairPanel = new LinearLayout(this);
        pairPanel.setOrientation(LinearLayout.VERTICAL);
        pairPanel.addView(button("Pair via notification", v -> startNotificationPairing()));
        LinearLayout row1 = row();
        pairPort = field("Pairing port", InputType.TYPE_CLASS_NUMBER);
        pairCode = field("Pairing code", InputType.TYPE_CLASS_NUMBER);
        Button pairBtn = button("Pair", v -> pair());
        row1.addView(pairPort, weight());
        row1.addView(pairCode, weight());
        row1.addView(pairBtn);
        pairPanel.addView(row1);

        LinearLayout row2 = row();
        connectPort = field("Connect port (blank = auto)", InputType.TYPE_CLASS_NUMBER);
        row2.addView(connectPort, weight());
        row2.addView(button("Connect", v -> connect()));
        row2.addView(button("Dev opts", v -> startActivity(
                new Intent(Settings.ACTION_APPLICATION_DEVELOPMENT_SETTINGS))));
        pairPanel.addView(row2);
        root.addView(pairPanel);

        outputScroll = new ScrollView(this);
        output = new TextView(this);
        output.setTypeface(Typeface.MONOSPACE);
        output.setTextSize(12);
        output.setTextIsSelectable(true);
        outputScroll.addView(output);
        root.addView(outputScroll, new LinearLayout.LayoutParams(-1, 0, 1f));

        LinearLayout row3 = row();
        cmdInput = field("command, e.g. refresh rate 144", InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS);
        cmdInput.setImeOptions(EditorInfo.IME_ACTION_SEND);
        cmdInput.setSingleLine(true);
        cmdInput.setOnEditorActionListener((v, id, e) -> {
            if (id == EditorInfo.IME_ACTION_SEND || (e != null && e.getKeyCode() == KeyEvent.KEYCODE_ENTER)) { run(); return true; }
            return false;
        });
        row3.addView(button("↑", v -> recall(-1)));
        row3.addView(cmdInput, weight());
        row3.addView(button("Run", v -> run()));
        root.addView(row3);
        return root;
    }

    private void pair() {
        String port = pairPort.getText().toString().trim();
        String code = pairCode.getText().toString().trim();
        if (port.isEmpty() || code.isEmpty()) { print("Enter pairing port and code.\n"); return; }
        setStatus("Pairing…");
        worker.execute(() -> {
            try {
                boolean ok = AdbManager.get(this).pair("127.0.0.1", Integer.parseInt(port), code);
                if (!ok) throw new IllegalStateException("pairing rejected");
                prefs.edit().putBoolean("paired", true).apply();
                print("Paired. Connecting…\n");
                ui.post(this::connect);
            } catch (Throwable t) {
                setStatus("Pair failed");
                print("Pair failed: " + t + "\n");
            }
        });
    }

    private void connect() {
        String port = connectPort.getText().toString().trim();
        setStatus("Connecting…");
        worker.execute(() -> {
            try {
                AdbManager m = AdbManager.get(this);
                if (m.isConnected()) { connected(); return; }
                boolean ok = port.isEmpty() ? m.autoConnect(this, 10_000) : m.connect(Integer.parseInt(port));
                if (!ok) throw new IllegalStateException(port.isEmpty()
                        ? "no wireless debugging service found (is it ON? enter the port from the Wireless debugging screen)"
                        : "connect failed");
                connected();
            } catch (Throwable t) {
                setStatus("Disconnected");
                print("Connect failed: " + t + "\n");
            }
        });
    }

    private void connected() {
        setStatus("Connected ✓  (type 'help')");
        ui.post(() -> pairPanel.setVisibility(View.GONE));
    }

    private void run() {
        String text = cmdInput.getText().toString().trim();
        if (text.isEmpty()) return;
        cmdInput.setText("");
        history.add(text);
        historyPos = history.size();

        final String cmd;
        try {
            cmd = Commands.translate(text);
        } catch (RuntimeException e) {
            print("$ " + text + "\nerror: " + e.getMessage() + "\n");
            return;
        }
        if (cmd == null) { output.setText(""); return; }
        if (cmd.isEmpty()) { print(Commands.HELP + "\n"); return; }

        print("$ " + text + (cmd.equals(text) ? "" : "\n  → " + cmd) + "\n");
        worker.execute(() -> {
            try {
                AdbManager m = AdbManager.get(this);
                if (!m.isConnected()) { print("not connected\n"); ui.post(() -> pairPanel.setVisibility(View.VISIBLE)); return; }
                print(m.exec(cmd));
            } catch (Throwable t) {
                print("error: " + t + "\n");
                setStatus("Disconnected");
                ui.post(() -> pairPanel.setVisibility(View.VISIBLE));
            }
        });
    }

    private void recall(int dir) {
        if (history.isEmpty()) return;
        historyPos = Math.max(0, Math.min(history.size() - 1, historyPos + dir));
        cmdInput.setText(history.get(historyPos));
        cmdInput.setSelection(cmdInput.length());
    }

    private void print(String s) {
        ui.post(() -> {
            output.append(s.endsWith("\n") ? s : s + "\n");
            outputScroll.post(() -> outputScroll.fullScroll(View.FOCUS_DOWN));
        });
    }

    private void setStatus(String s) { ui.post(() -> status.setText(s)); }

    private LinearLayout row() { LinearLayout r = new LinearLayout(this); r.setOrientation(LinearLayout.HORIZONTAL); return r; }
    private LinearLayout.LayoutParams weight() { return new LinearLayout.LayoutParams(0, -2, 1f); }
    private EditText field(String hint, int type) { EditText e = new EditText(this); e.setHint(hint); e.setInputType(type); return e; }
    private Button button(String t, View.OnClickListener l) { Button x = new Button(this); x.setText(t); x.setAllCaps(false); x.setOnClickListener(l); return x; }
    private int dp(int v) { return (int) (v * getResources().getDisplayMetrics().density); }
}
