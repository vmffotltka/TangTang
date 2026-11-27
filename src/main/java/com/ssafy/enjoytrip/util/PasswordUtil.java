package com.ssafy.enjoytrip.util;

import java.security.GeneralSecurityException;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.util.Base64;

import javax.crypto.SecretKeyFactory;
import javax.crypto.spec.PBEKeySpec;

/**
 * 비밀번호 해시 (PBKDF2-HMAC-SHA256, 회원마다 다른 salt)
 * 저장 형식: pbkdf2$반복횟수$salt(base64)$hash(base64)
 */
public final class PasswordUtil {

	private static final String ALGORITHM = "PBKDF2WithHmacSHA256";
	private static final int ITERATIONS = 120_000;
	private static final int SALT_BYTES = 16;
	private static final int HASH_BITS = 256;
	private static final SecureRandom RANDOM = new SecureRandom();

	private PasswordUtil() {
	}

	public static String hash(String password) {
		byte[] salt = new byte[SALT_BYTES];
		RANDOM.nextBytes(salt);
		byte[] hash = pbkdf2(password.toCharArray(), salt, ITERATIONS);
		Base64.Encoder b64 = Base64.getEncoder();
		return "pbkdf2$" + ITERATIONS + "$" + b64.encodeToString(salt) + "$" + b64.encodeToString(hash);
	}

	public static boolean matches(String password, String stored) {
		if (password == null || stored == null) return false;
		String[] parts = stored.split("\\$");
		if (parts.length != 4 || !"pbkdf2".equals(parts[0])) return false;
		try {
			int iterations = Integer.parseInt(parts[1]);
			byte[] salt = Base64.getDecoder().decode(parts[2]);
			byte[] expected = Base64.getDecoder().decode(parts[3]);
			return MessageDigest.isEqual(expected, pbkdf2(password.toCharArray(), salt, iterations));
		} catch (IllegalArgumentException e) {
			return false;
		}
	}

	/** 비밀번호 찾기용 임시 비밀번호 (영문+숫자 10자 - 회원가입 규칙을 만족) */
	public static String temporaryPassword() {
		String letters = "abcdefghjkmnpqrstuvwxyz";
		String digits = "23456789";
		String all = letters + digits;
		StringBuilder sb = new StringBuilder("tmp");
		sb.append(letters.charAt(RANDOM.nextInt(letters.length())));
		sb.append(digits.charAt(RANDOM.nextInt(digits.length())));
		while (sb.length() < 10) sb.append(all.charAt(RANDOM.nextInt(all.length())));
		return sb.toString();
	}

	private static byte[] pbkdf2(char[] password, byte[] salt, int iterations) {
		try {
			PBEKeySpec spec = new PBEKeySpec(password, salt, iterations, HASH_BITS);
			return SecretKeyFactory.getInstance(ALGORITHM).generateSecret(spec).getEncoded();
		} catch (GeneralSecurityException e) {
			throw new IllegalStateException(e);
		}
	}
}
