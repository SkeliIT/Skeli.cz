package com.github.skeliit.web.admin;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpSession;

/** Je přihlášený člověk správce? Jedno místo pro celý admin (navíc k AdminFilter, který hlídá adresy). */
final class AdminAuth {
    private AdminAuth() { }

    static boolean isAdmin(HttpServletRequest req) {
        return isAdmin(req.getSession(false));
    }

    static boolean isAdmin(HttpSession session) {
        Object role = session == null ? null : session.getAttribute("role");
        return role != null && "ADMIN".equals(role.toString());
    }
}
