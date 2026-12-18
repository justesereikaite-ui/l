package com.example.callwarningadmin;

import java.nio.charset.StandardCharsets;
import java.security.KeyFactory;
import java.security.PrivateKey;
import java.security.Signature;
import java.security.spec.PKCS8EncodedKeySpec;
import java.util.Base64;

/** Builds the ES256 provider token Apple's push service requires. Pure Java, no Android APIs. */
public final class ApnsJwt {
    private ApnsJwt() {}

    public static PrivateKey parseP8(String pem) throws Exception {
        String b64 = pem.replace("-----BEGIN PRIVATE KEY-----", "")
                .replace("-----END PRIVATE KEY-----", "").replaceAll("\\s", "");
        if (b64.isEmpty()) throw new IllegalArgumentException("Empty .p8 key");
        return KeyFactory.getInstance("EC").generatePrivate(new PKCS8EncodedKeySpec(Base64.getDecoder().decode(b64)));
    }

    public static String create(PrivateKey key, String keyId, String teamId, long issuedAtSeconds) throws Exception {
        Base64.Encoder enc = Base64.getUrlEncoder().withoutPadding();
        String head = enc.encodeToString(("{\"alg\":\"ES256\",\"kid\":\"" + keyId + "\"}").getBytes(StandardCharsets.UTF_8));
        String body = enc.encodeToString(("{\"iss\":\"" + teamId + "\",\"iat\":" + issuedAtSeconds + "}").getBytes(StandardCharsets.UTF_8));
        Signature s = Signature.getInstance("SHA256withECDSA");
        s.initSign(key);
        s.update((head + "." + body).getBytes(StandardCharsets.UTF_8));
        return head + "." + body + "." + enc.encodeToString(derToRaw(s.sign(), 32));
    }

    /** Converts a DER ECDSA signature to the fixed-width r||s form JWT uses. */
    static byte[] derToRaw(byte[] der, int size) {
        int i = 2;
        if ((der[1] & 0x80) != 0) i += der[1] & 0x7f;
        byte[] out = new byte[size * 2];
        for (int part = 0; part < 2; part++) {
            if (der[i] != 0x02) throw new IllegalArgumentException("bad DER");
            int len = der[i + 1] & 0xff;
            int start = i + 2;
            while (len > size && der[start] == 0) { start++; len--; }
            if (len > size) throw new IllegalArgumentException("bad DER length");
            System.arraycopy(der, start, out, part * size + (size - len), len);
            i = start + len;
        }
        return out;
    }
}
