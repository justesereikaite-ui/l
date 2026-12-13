package com.adele.adbshell;

import android.content.Context;
import android.os.Build;

import org.bouncycastle.cert.X509v3CertificateBuilder;
import org.bouncycastle.cert.jcajce.JcaX509CertificateConverter;
import org.bouncycastle.cert.jcajce.JcaX509v3CertificateBuilder;
import org.bouncycastle.asn1.x500.X500Name;
import org.bouncycastle.jce.provider.BouncyCastleProvider;
import org.bouncycastle.operator.ContentSigner;
import org.bouncycastle.operator.jcajce.JcaContentSignerBuilder;

import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.InputStream;
import java.math.BigInteger;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.security.KeyFactory;
import java.security.KeyPair;
import java.security.KeyPairGenerator;
import java.security.PrivateKey;
import java.security.cert.Certificate;
import java.security.cert.CertificateFactory;
import java.security.spec.PKCS8EncodedKeySpec;
import java.io.ByteArrayInputStream;
import java.util.Date;

import io.github.muntashirakon.adb.AbsAdbConnectionManager;
import io.github.muntashirakon.adb.AdbStream;

/** Holds this app's persistent ADB identity (RSA key + self-signed cert) and the connection. */
public final class AdbManager extends AbsAdbConnectionManager {
    private static AdbManager instance;

    private final PrivateKey privateKey;
    private final Certificate certificate;

    public static synchronized AdbManager get(Context ctx) throws Exception {
        if (instance == null) instance = new AdbManager(ctx.getApplicationContext());
        return instance;
    }

    private AdbManager(Context ctx) throws Exception {
        // Pairing needs TLS 1.3 keying-material export; the platform provider may not expose it.
        java.security.Security.insertProviderAt(org.conscrypt.Conscrypt.newProvider(), 1);
        setApi(Build.VERSION.SDK_INT);
        setHostAddress("127.0.0.1");
        File keyFile = new File(ctx.getFilesDir(), "adb_key.pk8");
        File certFile = new File(ctx.getFilesDir(), "adb_cert.der");
        if (keyFile.exists() && certFile.exists()) {
            privateKey = KeyFactory.getInstance("RSA")
                    .generatePrivate(new PKCS8EncodedKeySpec(Files.readAllBytes(keyFile.toPath())));
            certificate = CertificateFactory.getInstance("X.509")
                    .generateCertificate(new ByteArrayInputStream(Files.readAllBytes(certFile.toPath())));
        } else {
            KeyPairGenerator gen = KeyPairGenerator.getInstance("RSA");
            gen.initialize(2048);
            KeyPair kp = gen.generateKeyPair();
            X500Name name = new X500Name("CN=AdbShell");
            Date from = new Date();
            Date to = new Date(from.getTime() + 30L * 365 * 24 * 3600 * 1000);
            X509v3CertificateBuilder b = new JcaX509v3CertificateBuilder(
                    name, BigInteger.valueOf(System.currentTimeMillis()), from, to, name, kp.getPublic());
            ContentSigner signer = new JcaContentSignerBuilder("SHA256withRSA")
                    .setProvider(new BouncyCastleProvider()).build(kp.getPrivate());
            privateKey = kp.getPrivate();
            certificate = new JcaX509CertificateConverter()
                    .setProvider(new BouncyCastleProvider()).getCertificate(b.build(signer));
            Files.write(keyFile.toPath(), privateKey.getEncoded());
            Files.write(certFile.toPath(), certificate.getEncoded());
        }
    }

    @Override protected PrivateKey getPrivateKey() { return privateKey; }
    @Override protected Certificate getCertificate() { return certificate; }
    @Override protected String getDeviceName() { return "AdbShell"; }

    /** Runs one shell command and returns combined stdout/stderr. */
    public String exec(String cmd) throws Exception {
        try (AdbStream s = openStream("shell:" + cmd); InputStream in = s.openInputStream()) {
            ByteArrayOutputStream out = new ByteArrayOutputStream();
            byte[] buf = new byte[8192];
            int n;
            while ((n = in.read(buf)) > 0) {
                out.write(buf, 0, n);
                if (out.size() > 4 * 1024 * 1024) { out.write("\n[output truncated]".getBytes()); break; }
            }
            return out.toString(StandardCharsets.UTF_8.name());
        }
    }
}
