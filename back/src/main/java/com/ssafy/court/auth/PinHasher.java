package com.ssafy.court.auth;

import java.nio.charset.StandardCharsets;
import java.util.HexFormat;
import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.stereotype.Component;

/** The server-held pepper prevents a database-only leak from exposing a 10,000-value PIN space. */
@Component
public class PinHasher {
    private final BCryptPasswordEncoder bcrypt = new BCryptPasswordEncoder();
    private final byte[] pepper;
    public PinHasher(@Value("${court.access.pin-pepper:${jwt.secret}}") String pepper) {
        this.pepper = pepper.getBytes(StandardCharsets.UTF_8);
    }
    public String hash(String number, String pin) { return bcrypt.encode(material(number, pin)); }
    public boolean matches(String number, String pin, String hash) {
        return bcrypt.matches(material(number, pin), hash);
    }
    private String material(String number, String pin) {
        try {
            Mac mac = Mac.getInstance("HmacSHA256");
            mac.init(new SecretKeySpec(pepper, "HmacSHA256"));
            return HexFormat.of().formatHex(mac.doFinal((number + ":" + pin).getBytes(StandardCharsets.UTF_8)));
        } catch (java.security.GeneralSecurityException e) {
            throw new IllegalStateException("PIN hashing unavailable", e);
        }
    }
}
