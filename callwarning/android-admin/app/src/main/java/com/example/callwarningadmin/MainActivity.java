package com.example.callwarningadmin;

import android.app.Activity;
import android.content.SharedPreferences;
import android.net.Uri;
import android.os.Bundle;
import android.view.ViewGroup;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.Button;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.TextView;

/** Wraps the admin web page served by the CallWarning server. */
public class MainActivity extends Activity {
    private static final String PREFS = "cfg";
    private static final String KEY_URL = "url";
    private WebView web;

    @Override
    protected void onCreate(Bundle b) {
        super.onCreate(b);
        String url = getSharedPreferences(PREFS, MODE_PRIVATE).getString(KEY_URL, null);
        if (url == null) showSetup(null); else showPanel(url);
    }

    private void showSetup(String error) {
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setPadding(40, 80, 40, 40);
        TextView t = new TextView(this);
        t.setText("Enter your warning server address (https://...)");
        EditText in = new EditText(this);
        in.setSingleLine(true);
        in.setHint("https://warn.yourdomain.com");
        Button save = new Button(this);
        save.setText("Save");
        TextView err = new TextView(this);
        if (error != null) err.setText(error);
        save.setOnClickListener(v -> {
            String u = in.getText().toString().trim();
            Uri uri = Uri.parse(u);
            if (!"https".equals(uri.getScheme()) || uri.getHost() == null) {
                err.setText("Must be a full https:// address");
                return;
            }
            getSharedPreferences(PREFS, MODE_PRIVATE).edit().putString(KEY_URL, u).apply();
            showPanel(u);
        });
        root.addView(t); root.addView(in); root.addView(save); root.addView(err);
        setContentView(root);
    }

    private void showPanel(String url) {
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        Button change = new Button(this);
        change.setText("Change server");
        change.setOnClickListener(v -> {
            getSharedPreferences(PREFS, MODE_PRIVATE).edit().remove(KEY_URL).apply();
            showSetup(null);
        });
        web = new WebView(this);
        web.getSettings().setJavaScriptEnabled(true);
        web.getSettings().setDomStorageEnabled(true);
        web.setWebViewClient(new WebViewClient());
        root.addView(change, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        root.addView(web, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f));
        setContentView(root);
        web.loadUrl(url);
    }

    @Override
    public void onBackPressed() {
        if (web != null && web.canGoBack()) web.goBack(); else super.onBackPressed();
    }
}
