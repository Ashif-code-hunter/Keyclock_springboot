package com.example.helloworld.security;

import org.springframework.stereotype.Component;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.util.Base64;

/**
 * Utility class for PKCE (Proof Key for Code Exchange) operations.
 * 
 * PKCE is an extension to the OAuth 2.0 Authorization Code flow that provides
 * additional security for public clients by preventing authorization code
 * interception attacks. It works by having the client generate a secret
 * code verifier and a derived code challenge.
 * 
 * This class provides methods to:
 * 1. Generate a cryptographically secure random code verifier
 * 2. Generate a code challenge by applying SHA-256 hashing to the code verifier
 * 
 * The code challenge is sent with the authorization request, and the code verifier
 * is sent with the token request. The authorization server verifies that the
 * code challenge corresponds to the code verifier, ensuring that only the original
 * client can exchange the authorization code for a token.
 * 
 * References:
 * - RFC 7636: Proof Key for Code Exchange by OAuth Public Clients
 *   https://tools.ietf.org/html/rfc7636
 */
@Component
public class PkceUtil {

    /**
     * Generates a random code verifier for PKCE.
     * 
     * The code verifier is a cryptographically random string using the
     * characters [A-Z], [a-z], [0-9], "-", ".", "_", and "~".
     * 
     * According to RFC 7636, the code verifier should have a minimum length
     * of 43 characters and a maximum length of 128 characters. This implementation
     * uses 64 bytes (resulting in approximately 86 characters after Base64 encoding),
     * which provides sufficient security while remaining within the size limits.
     * 
     * @return A URL-safe Base64-encoded random string to be used as the code verifier
     */
    public String generateCodeVerifier() {
        SecureRandom secureRandom = new SecureRandom();
        byte[] codeVerifier = new byte[64];
        secureRandom.nextBytes(codeVerifier);
        return Base64.getUrlEncoder().withoutPadding().encodeToString(codeVerifier);
    }

    /**
     * Generates a code challenge using SHA-256 algorithm from the code verifier.
     * 
     * The code challenge is derived from the code verifier by applying the SHA-256
     * cryptographic hash function and then encoding the result with Base64URL encoding.
     * This is known as the S256 code challenge method in the PKCE specification.
     * 
     * The process is:
     * 1. Convert the code verifier to ASCII bytes
     * 2. Apply the SHA-256 hash function to get a digest
     * 3. Encode the digest using Base64URL encoding without padding
     * 
     * This method follows the requirements in RFC 7636 Section 4.2:
     * code_challenge = BASE64URL-ENCODE(SHA256(ASCII(code_verifier)))
     * 
     * @param codeVerifier The original code verifier string
     * @return The code challenge derived from the code verifier
     * @throws IllegalStateException if the SHA-256 algorithm is not available
     */
    public String generateCodeChallenge(String codeVerifier) {
        try {
            byte[] bytes = codeVerifier.getBytes(StandardCharsets.US_ASCII);
            MessageDigest messageDigest = MessageDigest.getInstance("SHA-256");
            messageDigest.update(bytes, 0, bytes.length);
            byte[] digest = messageDigest.digest();
            return Base64.getUrlEncoder().withoutPadding().encodeToString(digest);
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException("SHA-256 algorithm not available", e);
        }
    }
}
