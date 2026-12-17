package app.cachecleaner;

import java.io.IOException;
import java.nio.file.FileVisitResult;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.SimpleFileVisitor;
import java.nio.file.attribute.BasicFileAttributes;

/** Pure file logic, no Android dependencies. Symlinks are removed, never followed. */
final class CacheCleaner {
    static final class Result {
        long files;
        long bytes;
        long failed;

        void add(Result o) {
            files += o.files;
            bytes += o.bytes;
            failed += o.failed;
        }
    }

    private CacheCleaner() {}

    /** Empties {@code dir} (keeps the directory itself). With apply=false only measures. */
    static Result emptyDirectory(Path dir, boolean apply) {
        Result r = new Result();
        if (dir == null || !Files.isDirectory(dir, java.nio.file.LinkOption.NOFOLLOW_LINKS)) {
            return r;
        }
        try {
            Files.walkFileTree(dir, new SimpleFileVisitor<Path>() {
                @Override
                public FileVisitResult visitFile(Path f, BasicFileAttributes a) {
                    long size = a.isSymbolicLink() ? 0 : a.size();
                    if (apply) {
                        try {
                            Files.delete(f);
                        } catch (IOException e) {
                            r.failed++;
                            return FileVisitResult.CONTINUE;
                        }
                    }
                    r.files++;
                    r.bytes += size;
                    return FileVisitResult.CONTINUE;
                }

                @Override
                public FileVisitResult visitFileFailed(Path f, IOException e) {
                    r.failed++;
                    return FileVisitResult.CONTINUE;
                }

                @Override
                public FileVisitResult postVisitDirectory(Path d, IOException e) {
                    if (apply && !d.equals(dir)) {
                        try {
                            Files.delete(d);
                        } catch (IOException ignored) {
                            // non-empty because a child was locked; already counted as failed
                        }
                    }
                    return FileVisitResult.CONTINUE;
                }
            });
        } catch (IOException e) {
            r.failed++;
        }
        return r;
    }

    static String human(long n) {
        double s = n;
        String[] u = {"B", "KB", "MB", "GB", "TB"};
        int i = 0;
        while (s >= 1024 && i < u.length - 1) {
            s /= 1024;
            i++;
        }
        return i == 0 ? n + " B" : String.format(java.util.Locale.US, "%.1f %s", s, u[i]);
    }
}
