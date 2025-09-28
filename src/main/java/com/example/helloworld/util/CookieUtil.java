package com.example.helloworld.util;

import jakarta.servlet.http.Cookie;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.stereotype.Component;
import org.springframework.util.SerializationUtils;

import java.util.Base64;
import java.util.Optional;

/**
 * Utility class for managing HTTP cookies in the application.
 * 
 * This class provides methods for common cookie operations:
 * 1. Adding cookies to HTTP responses
 * 2. Retrieving cookies from HTTP requests
 * 3. Deleting cookies
 * 4. Serializing and deserializing objects to/from cookies
 * 
 * It's particularly used for JWT token management, storing tokens in cookies
 * to maintain user sessions across requests. The class implements security
 * best practices for cookies, such as:
 * 
 * - Setting HttpOnly flag to prevent JavaScript access to sensitive cookies
 * - Configuring cookie expiration times
 * - Providing secure cookie options for HTTPS environments
 * 
 * The utility is used by controllers and security components to manage
 * authentication state via cookies.
 */

@Component
public class CookieUtil {

    public static final String JWT_TOKEN_COOKIE_NAME = "jwt_token";
    private static final int DEFAULT_COOKIE_MAX_AGE = 3600; // 1 hour

    public void addCookie(HttpServletResponse response, String name, String value, int maxAge) {
        Cookie cookie = new Cookie(name, value);
        cookie.setPath("/");
        cookie.setHttpOnly(true);
        cookie.setMaxAge(maxAge);
        cookie.setSecure(false); // Set to true in production with HTTPS
        response.addCookie(cookie);
    }

    public void addCookie(HttpServletResponse response, String name, String value) {
        addCookie(response, name, value, DEFAULT_COOKIE_MAX_AGE);
    }

    public void deleteCookie(HttpServletRequest request, HttpServletResponse response, String name) {
        Cookie[] cookies = request.getCookies();
        if (cookies != null) {
            for (Cookie cookie : cookies) {
                if (cookie.getName().equals(name)) {
                    cookie.setValue("");
                    cookie.setPath("/");
                    cookie.setMaxAge(0);
                    response.addCookie(cookie);
                    break;
                }
            }
        }
    }

    public Optional<String> getCookieValue(HttpServletRequest request, String name) {
        Cookie[] cookies = request.getCookies();
        if (cookies != null) {
            for (Cookie cookie : cookies) {
                if (cookie.getName().equals(name)) {
                    return Optional.of(cookie.getValue());
                }
            }
        }
        return Optional.empty();
    }

    public Optional<Cookie> getCookie(HttpServletRequest request, String name) {
        Cookie[] cookies = request.getCookies();
        if (cookies != null) {
            for (Cookie cookie : cookies) {
                if (cookie.getName().equals(name)) {
                    return Optional.of(cookie);
                }
            }
        }
        return Optional.empty();
    }

    // For storing objects in cookies
    public String serialize(Object object) {
        return Base64.getUrlEncoder().encodeToString(SerializationUtils.serialize(object));
    }

    // For retrieving objects from cookies
    public <T> T deserialize(Cookie cookie, Class<T> cls) {
        return cls.cast(SerializationUtils.deserialize(
                Base64.getUrlDecoder().decode(cookie.getValue())
        ));
    }
}
