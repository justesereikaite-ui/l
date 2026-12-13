package com.adele.adbshell;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.RemoteInput;
import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.content.pm.ServiceInfo;
import android.net.nsd.NsdManager;
import android.net.nsd.NsdServiceInfo;
import android.os.Bundle;
import android.os.IBinder;

import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/**
 * Discovers the Wireless Debugging pairing port via mDNS (_adb-tls-pairing._tcp) and shows a
 * notification with an inline text field for the 6-digit code, so pairing works without leaving Settings.
 */
public class PairingService extends Service {
    public static final String ACTION_START = "start";
    public static final String ACTION_REPLY = "reply";
    public static final String ACTION_STOP = "stop";
    public static final String ACTION_PAIRED = "com.adele.adbshell.PAIRED";
    private static final String CHANNEL = "pairing";
    private static final String KEY_CODE = "code";
    private static final int NOTIF_ID = 1;

    private final ExecutorService worker = Executors.newSingleThreadExecutor();
    private NsdManager nsd;
    private NsdManager.DiscoveryListener discovery;
    private volatile int pairingPort = -1;

    public static void start(Context ctx) {
        ctx.startForegroundService(new Intent(ctx, PairingService.class).setAction(ACTION_START));
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        String action = intent != null ? intent.getAction() : ACTION_START;
        if (ACTION_REPLY.equals(action)) {
            Bundle r = RemoteInput.getResultsFromIntent(intent);
            CharSequence code = r != null ? r.getCharSequence(KEY_CODE) : null;
            onCode(code == null ? "" : code.toString().trim());
        } else if (ACTION_STOP.equals(action)) {
            stopSelf();
        } else {
            createChannel();
            startForeground(NOTIF_ID, build("Searching for pairing service…",
                    "Wireless debugging → Pair device with pairing code", false),
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE);
            startDiscovery();
        }
        return START_NOT_STICKY;
    }

    private void startDiscovery() {
        if (discovery != null) return;
        nsd = getSystemService(NsdManager.class);
        discovery = new NsdManager.DiscoveryListener() {
            @Override public void onServiceFound(NsdServiceInfo s) {
                nsd.resolveService(s, new NsdManager.ResolveListener() {
                    @Override public void onResolveFailed(NsdServiceInfo i, int e) {}
                    @Override public void onServiceResolved(NsdServiceInfo i) {
                        pairingPort = i.getPort();
                        update("Pairing service found (port " + pairingPort + ")", "Tap Enter code and type the 6-digit code", true);
                    }
                });
            }
            @Override public void onServiceLost(NsdServiceInfo s) {
                pairingPort = -1;
                update("Searching for pairing service…", "Wireless debugging → Pair device with pairing code", false);
            }
            @Override public void onDiscoveryStarted(String t) {}
            @Override public void onDiscoveryStopped(String t) {}
            @Override public void onStartDiscoveryFailed(String t, int e) { update("Discovery failed (" + e + ")", "Use the manual fields in the app", false); }
            @Override public void onStopDiscoveryFailed(String t, int e) {}
        };
        nsd.discoverServices("_adb-tls-pairing._tcp", NsdManager.PROTOCOL_DNS_SD, discovery);
    }

    private void onCode(String code) {
        int port = pairingPort;
        if (!code.matches("\\d{6}")) { update("Code must be 6 digits", "Try again", port > 0); return; }
        if (port <= 0) { update("Pairing service not found", "Open the pairing code dialog first", false); return; }
        update("Pairing…", "port " + port, false);
        worker.execute(() -> {
            try {
                if (!AdbManager.get(this).pair("127.0.0.1", port, code)) throw new IllegalStateException("rejected");
                getSharedPreferences("adbshell", MODE_PRIVATE).edit().putBoolean("paired", true).apply();
                sendBroadcast(new Intent(ACTION_PAIRED).setPackage(getPackageName()));
                getSystemService(NotificationManager.class).notify(NOTIF_ID + 1, new Notification.Builder(this, CHANNEL)
                        .setSmallIcon(android.R.drawable.stat_sys_data_bluetooth)
                        .setContentTitle("Paired ✓").setContentText("Open ADB Shell to run commands")
                        .setContentIntent(openApp()).setAutoCancel(true).build());
                stopSelf();
            } catch (Throwable t) {
                android.util.Log.e("AdbShell", "pair failed", t);
                Throwable root = t; while (root.getCause() != null) root = root.getCause();
                String why = t.getClass().getSimpleName() + ": " + t.getMessage()
                        + (root != t ? " / cause " + root.getClass().getSimpleName() + ": " + root.getMessage() : "");
                getSharedPreferences("adbshell", MODE_PRIVATE).edit().putString("last_error", why).apply();
                update("Pairing failed", why, pairingPort > 0);
            }
        });
    }

    private void update(String title, String text, boolean withInput) {
        getSystemService(NotificationManager.class).notify(NOTIF_ID, build(title, text, withInput));
    }

    private Notification build(String title, String text, boolean withInput) {
        Notification.Builder b = new Notification.Builder(this, CHANNEL)
                .setSmallIcon(android.R.drawable.stat_sys_data_bluetooth)
                .setContentTitle(title).setContentText(text)
                .setStyle(new Notification.BigTextStyle().bigText(text))
                .setOngoing(true).setOnlyAlertOnce(!withInput)
                .setContentIntent(openApp())
                .addAction(new Notification.Action.Builder(null, "Cancel",
                        PendingIntent.getService(this, 2, new Intent(this, PairingService.class).setAction(ACTION_STOP),
                                PendingIntent.FLAG_IMMUTABLE)).build());
        if (withInput) {
            RemoteInput input = new RemoteInput.Builder(KEY_CODE).setLabel("6-digit pairing code").build();
            PendingIntent reply = PendingIntent.getService(this, 1,
                    new Intent(this, PairingService.class).setAction(ACTION_REPLY),
                    PendingIntent.FLAG_MUTABLE | PendingIntent.FLAG_UPDATE_CURRENT);
            b.addAction(new Notification.Action.Builder(null, "Enter code", reply).addRemoteInput(input).build());
        }
        return b.build();
    }

    private PendingIntent openApp() {
        return PendingIntent.getActivity(this, 0, new Intent(this, MainActivity.class), PendingIntent.FLAG_IMMUTABLE);
    }

    private void createChannel() {
        getSystemService(NotificationManager.class).createNotificationChannel(
                new NotificationChannel(CHANNEL, "Pairing", NotificationManager.IMPORTANCE_HIGH));
    }

    @Override
    public void onDestroy() {
        if (discovery != null) try { nsd.stopServiceDiscovery(discovery); } catch (Exception ignored) {}
        worker.shutdown();
        super.onDestroy();
    }

    @Override public IBinder onBind(Intent i) { return null; }
}
