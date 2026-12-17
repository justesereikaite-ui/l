package app.cachecleaner;

import android.Manifest;
import android.app.Activity;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Environment;
import android.os.storage.StorageManager;
import android.provider.Settings;
import android.view.View;
import android.widget.Button;
import android.widget.CheckBox;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

import java.io.File;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;

public class MainActivity extends Activity {
    private static final class Category {
        final String name;
        final List<File> dirs = new ArrayList<>();
        final boolean needsStorageAccess;
        CheckBox box;

        Category(String name, boolean needsStorageAccess) {
            this.name = name;
            this.needsStorageAccess = needsStorageAccess;
        }
    }

    private final List<Category> categories = new ArrayList<>();
    private TextView log;
    private boolean busy;

    @Override
    protected void onCreate(Bundle b) {
        super.onCreate(b);
        buildCategories();

        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        int pad = (int) (16 * getResources().getDisplayMetrics().density);
        root.setPadding(pad, pad, pad, pad);

        TextView note = new TextView(this);
        note.setText("Android does not let an app clear other apps' caches. This app clears its own "
                + "caches, shared-storage thumbnails and (Android 10 and older) other apps' cache "
                + "folders. For everything else use the system storage screen.");
        root.addView(note);

        for (Category c : categories) {
            c.box = new CheckBox(this);
            c.box.setText(c.name);
            c.box.setChecked(true);
            root.addView(c.box);
        }

        root.addView(button("Scan (preview)", v -> run(false)));
        root.addView(button("Clean selected", v -> run(true)));
        root.addView(button("Grant storage access", v -> requestStorageAccess()));
        root.addView(button("Open system storage settings", v -> openSystemStorage()));

        log = new TextView(this);
        log.setTextIsSelectable(true);
        root.addView(log);

        ScrollView sv = new ScrollView(this);
        sv.addView(root);
        setContentView(sv);
    }

    private Button button(String text, View.OnClickListener l) {
        Button btn = new Button(this);
        btn.setText(text);
        btn.setOnClickListener(l);
        return btn;
    }

    private void buildCategories() {
        Category own = new Category("This app's cache", false);
        own.dirs.add(getCacheDir());
        own.dirs.add(getCodeCacheDir());
        categories.add(own);

        Category ext = new Category("This app's external cache", false);
        for (File f : getExternalCacheDirs()) {
            if (f != null) ext.dirs.add(f);
        }
        categories.add(ext);

        File sd = Environment.getExternalStorageDirectory();
        Category thumbs = new Category("Thumbnails on shared storage (.thumbnails)", true);
        thumbs.dirs.add(new File(sd, ".thumbnails"));
        thumbs.dirs.add(new File(sd, "DCIM/.thumbnails"));
        thumbs.dirs.add(new File(sd, "Pictures/.thumbnails"));
        categories.add(thumbs);

        if (Build.VERSION.SDK_INT <= Build.VERSION_CODES.Q) {
            Category others = new Category("Other apps' cache folders (Android 10 and older)", true);
            File[] pkgs = new File(sd, "Android/data").listFiles();
            if (pkgs != null) {
                for (File p : pkgs) others.dirs.add(new File(p, "cache"));
            }
            categories.add(others);
        }
    }

    private boolean hasStorageAccess() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            return Environment.isExternalStorageManager();
        }
        return checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE)
                == PackageManager.PERMISSION_GRANTED;
    }

    private void requestStorageAccess() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            Intent i = new Intent(Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION,
                    Uri.parse("package:" + getPackageName()));
            startActivity(i);
        } else {
            requestPermissions(new String[]{Manifest.permission.WRITE_EXTERNAL_STORAGE}, 1);
        }
    }

    private void openSystemStorage() {
        try {
            startActivity(new Intent(StorageManager.ACTION_MANAGE_STORAGE));
        } catch (Exception e) {
            startActivity(new Intent(Settings.ACTION_INTERNAL_STORAGE_SETTINGS));
        }
    }

    private void run(boolean apply) {
        if (busy) return;
        busy = true;
        log.setText(apply ? "Cleaning...\n" : "Scanning...\n");
        final boolean access = hasStorageAccess();
        new Thread(() -> {
            StringBuilder sb = new StringBuilder();
            CacheCleaner.Result total = new CacheCleaner.Result();
            for (Category c : categories) {
                if (!c.box.isChecked()) continue;
                if (c.needsStorageAccess && !access) {
                    sb.append("- ").append(c.name).append(": skipped (storage access not granted)\n");
                    continue;
                }
                CacheCleaner.Result r = new CacheCleaner.Result();
                for (File d : c.dirs) {
                    Path p = d.toPath();
                    r.add(CacheCleaner.emptyDirectory(p, apply));
                }
                sb.append("- ").append(c.name).append(": ")
                        .append(apply ? "removed " : "would remove ")
                        .append(r.files).append(" files, ").append(CacheCleaner.human(r.bytes));
                if (r.failed > 0) sb.append(", ").append(r.failed).append(" locked/denied");
                sb.append('\n');
                total.add(r);
            }
            sb.append("\nTotal: ").append(total.files).append(" files, ")
                    .append(CacheCleaner.human(total.bytes)).append(apply ? "" : " reclaimable");
            final String out = sb.toString();
            runOnUiThread(() -> {
                log.setText(out);
                busy = false;
            });
        }).start();
    }
}
