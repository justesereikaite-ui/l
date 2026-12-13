package com.adele.adbshell;

import java.util.Locale;

/** Translates friendly commands ("refresh rate 144") into shell commands. Anything unknown is passed through raw. */
public final class Commands {
    private Commands() {}

    public static final String HELP =
            "Shortcuts (anything else runs as a raw shell command):\n" +
            "  refresh rate <hz>        e.g. refresh rate 144\n" +
            "  refresh rate reset\n" +
            "  refresh rate             show supported + current\n" +
            "  show fps on|off          refresh-rate overlay (dev option)\n" +
            "  brightness <0-255>\n" +
            "  brightness auto\n" +
            "  animations <scale>|off   e.g. animations 0.5\n" +
            "  dpi <value>|reset\n" +
            "  resolution <WxH>|reset\n" +
            "  timeout <seconds>        screen off timeout\n" +
            "  dark mode on|off\n" +
            "  battery saver on|off\n" +
            "  wifi on|off\n" +
            "  bluetooth on|off\n" +
            "  kill <package>\n" +
            "  open <package>\n" +
            "  apps                     list user packages\n" +
            "  battery                  battery info\n" +
            "  reboot\n" +
            "  clear                    clear the screen\n" +
            "  help";

    // Refresh rates the panel reports in its display modes, as integers.
    static final String SUPPORTED =
            "MODES=$(dumpsys display | grep -o 'fps=[0-9.]*' | cut -d= -f2 | awk '{printf \"%d\\n\", $1+0.5}' | sort -un | tr '\\n' ' '); ";
    // What the display is actually running at right now.
    static final String CURRENT =
            "echo \"settings: peak=$(settings get system peak_refresh_rate) min=$(settings get system min_refresh_rate) samsung_mode=$(settings get secure refresh_rate_mode)\"; " +
            "dumpsys display | grep -o -m1 'renderFrameRate [0-9.]*\\|mActiveRenderFrameRate=[0-9.]*\\|refreshRate=[0-9.]*' | head -1 | sed 's/^/active: /'";

    /** Caps the request to the highest supported mode, sets AOSP + Samsung keys, then reports the active rate. */
    static String refreshRateScript(int hz) {
        return SUPPORTED +
                "MAX=$(echo $MODES | tr ' ' '\\n' | sort -n | tail -1); " +
                "echo \"supported: $MODES\"; " +
                "T=" + hz + "; " +
                "if [ -n \"$MAX\" ] && [ $T -gt $MAX ]; then echo \"$T Hz not supported by this screen, using max $MAX Hz\"; T=$MAX; fi; " +
                "settings put system peak_refresh_rate $T.0; settings put system min_refresh_rate $T.0; " +
                // Samsung One UI: 0 = standard (60), 1 = adaptive, 2 = high fixed. Absent on non-Samsung.
                "if [ \"$(settings get secure refresh_rate_mode)\" != null ]; then " +
                "  if [ $T -gt 60 ]; then settings put secure refresh_rate_mode 2; else settings put secure refresh_rate_mode 0; fi; fi; " +
                "sleep 1; " + CURRENT;
    }

    /** Returns the shell command to run, "" for help, or null for "clear". */
    public static String translate(String input) {
        String raw = input.trim();
        String s = raw.toLowerCase(Locale.ROOT).replaceAll("\\s+", " ");
        String[] a = s.split(" ");

        if (s.equals("help") || s.equals("?")) return "";
        if (s.equals("clear") || s.equals("cls")) return null;

        if (s.equals("refresh rate") || s.equals("refresh rate modes") || s.equals("hz"))
            return SUPPORTED + "echo \"supported: $MODES\"; " + CURRENT;
        if (s.startsWith("refresh rate ") || s.startsWith("refreshrate ") || s.startsWith("hz ")) {
            String v = a[a.length - 1].replace("hz", "");
            if (v.equals("reset"))
                return "settings delete system peak_refresh_rate; settings delete system min_refresh_rate; " +
                        "settings put secure refresh_rate_mode 1 2>/dev/null; echo reset; " + CURRENT;
            float hz = Float.parseFloat(v);
            if (hz < 1 || hz > 1000) throw new IllegalArgumentException("refresh rate out of range");
            return refreshRateScript(Math.round(hz));
        }
        if (s.startsWith("show fps ")) {
            boolean on = a[2].equals("on");
            return "service call SurfaceFlinger 1034 i32 " + (on ? 1 : 0) + "; echo done";
        }
        if (a[0].equals("brightness") && a.length == 2) {
            if (a[1].equals("auto")) return "settings put system screen_brightness_mode 1; echo auto";
            int v = Integer.parseInt(a[1]);
            if (v < 0 || v > 255) throw new IllegalArgumentException("brightness 0-255");
            return "settings put system screen_brightness_mode 0; settings put system screen_brightness " + v + "; echo " + v;
        }
        if ((a[0].equals("animations") || a[0].equals("animation")) && a.length == 2) {
            String v = a[1].equals("off") ? "0" : String.valueOf(Float.parseFloat(a[1]));
            return "settings put global window_animation_scale " + v +
                    "; settings put global transition_animation_scale " + v +
                    "; settings put global animator_duration_scale " + v + "; echo " + v;
        }
        if (a[0].equals("dpi") && a.length == 2)
            return a[1].equals("reset") ? "wm density reset; wm density" : "wm density " + Integer.parseInt(a[1]) + "; wm density";
        if (a[0].equals("resolution") && a.length == 2) {
            if (a[1].equals("reset")) return "wm size reset; wm size";
            if (!a[1].matches("\\d+x\\d+")) throw new IllegalArgumentException("use WxH, e.g. 1080x2400");
            return "wm size " + a[1] + "; wm size";
        }
        if (a[0].equals("timeout") && a.length == 2)
            return "settings put system screen_off_timeout " + (Long.parseLong(a[1]) * 1000) + "; echo ok";
        if (s.startsWith("dark mode ")) return "cmd uimode night " + (a[2].equals("on") ? "yes" : "no");
        if (s.startsWith("battery saver ")) return "settings put global low_power " + (a[2].equals("on") ? 1 : 0) + "; echo ok";
        if (a[0].equals("wifi") && a.length == 2) return "svc wifi " + (a[1].equals("on") ? "enable" : "disable") + "; echo ok";
        if (a[0].equals("bluetooth") && a.length == 2) return "cmd bluetooth_manager " + (a[1].equals("on") ? "enable" : "disable") + "; echo ok";
        if (a[0].equals("kill") && a.length == 2) return "am force-stop " + raw.split("\\s+")[1] + "; echo stopped";
        if (a[0].equals("open") && a.length == 2) return "monkey -p " + raw.split("\\s+")[1] + " -c android.intent.category.LAUNCHER 1";
        if (s.equals("apps")) return "pm list packages -3";
        if (s.equals("battery")) return "dumpsys battery";

        return raw;
    }
}
