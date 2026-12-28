package com.github.skeliit.web.api;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.github.skeliit.I18n;
import com.github.skeliit.Db;
import com.github.skeliit.WebUtils;
import com.github.skeliit.dao.CommentDao;
import com.github.skeliit.dao.CommentDao.Kind;
import com.github.skeliit.dao.CommentDao.Ref;
import com.github.skeliit.dao.CommentDao.Sort;
import com.github.skeliit.dao.CommentDao.Viewer;
import com.github.skeliit.dao.NotificationDao;
import com.github.skeliit.model.CommentItem;
import com.github.skeliit.security.RequestLimiter;
import com.github.skeliit.web.auth.EmailVerification;
import com.github.skeliit.web.auth.LoginServlet;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Comments under lyrics and clips, for js/comments.js (the same for the song page and the Music page).
 *
 * GET  ?kind=lyric|video&target=<lyric id|YouTube id>&sort=top|new
 *      → {"total", "me": {...}, "artistAvatar", "items": [CommentItem with replies]}
 * POST action=add (kind, target, content, parent), edit (kind, id, content), delete (kind, id),
 *      vote (kind, id, vote=1|-1; the same vote again takes it back), pin / heart (kind, id, on=1|0).
 *      Answers JSON; with "back" (a path on this site, used by the forms on the profile page) it redirects.
 * Errors: 401 not signed in, 403 not allowed or e-mail not confirmed ({"error":"verify"}), 429 too many.
 */
@WebServlet(name = "CommentsApiServlet", urlPatterns = {"/api/comments"})
public class CommentsApiServlet extends HttpServlet {
    private static final ObjectMapper JSON = new ObjectMapper();
    private final CommentDao dao = new CommentDao();
    private final NotificationDao notifications = new NotificationDao();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        Kind kind = Kind.of(req.getParameter("kind"));
        String target = req.getParameter("target");
        if (kind == null || !kind.validTarget(target)) {
            resp.sendError(400);
            return;
        }
        Sort sort = "new".equals(req.getParameter("sort")) ? Sort.NEW : Sort.TOP;
        HttpSession s = req.getSession(false);
        try {
            Viewer viewer = viewer(s);
            List<CommentItem> items = dao.threads(kind, target, viewer, sort, "1".equals(req.getParameter("premiere")));   // premiere=1: záznam chatu z premiéry
            int total = 0;
            for (CommentItem it : items) {
                total += 1 + it.replies.size();
                nameTitle(req, it);
                for (CommentItem r : it.replies) nameTitle(req, r);
            }
            Map<String, Object> me = new LinkedHashMap<>();
            me.put("authed", viewer.userId() != null);
            me.put("canPost", viewer.userId() != null && EmailVerification.isVerified(s));
            me.put("artist", viewer.artist());
            me.put("avatar", s != null ? WebUtils.safeUrl((String) s.getAttribute("avatar_url"), "") : "");
            Map<String, Object> out = new LinkedHashMap<>();
            // u videí: total = běžné komentáře (i když se zrovna čte záznam), premiere = počet zpráv z premiéry (0 = přepínač se neukáže)
            int[] counts = kind == Kind.VIDEO ? dao.videoCounts(target, viewer) : new int[] { total, 0 };
            out.put("total", counts[0]);
            out.put("premiere", counts[1]);
            out.put("me", me);
            out.put("artistAvatar", dao.artistAvatar());
            out.put("items", items);
            resp.setHeader("Cache-Control", "no-store");
            write(resp, 200, out);
        } catch (SQLException e) {
            throw new ServletException(e);
        }
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        req.setCharacterEncoding("UTF-8");
        HttpSession s = req.getSession(false);
        Integer userId = s != null ? (Integer) s.getAttribute("userId") : null;
        String back = LoginServlet.safeNext(req.getParameter("back"));
        Kind kind = Kind.of(req.getParameter("kind"));
        String action = req.getParameter("action");
        if (userId == null) {
            answer(resp, back, 401, null);
            return;
        }
        if (kind == null || action == null) {
            answer(resp, back, 400, null);
            return;
        }
        try {
            Viewer viewer = viewer(s);
            if ("add".equals(action)) {
                add(req, resp, s, kind, viewer, back);
                return;
            }
            Integer id = number(req.getParameter("id"));
            Ref ref = id == null ? null : dao.find(kind, id);
            if (ref == null) {
                answer(resp, back, 404, null);
                return;
            }
            boolean mineOrAdmin = ref.userId() == userId || viewer.admin();
            switch (action) {
                case "edit" -> {
                    String content = WebUtils.cleanComment(req.getParameter("content"));
                    if (!mineOrAdmin) { answer(resp, back, 403, null); return; }
                    if (content == null) { answer(resp, back, 400, null); return; }
                    dao.edit(kind, ref.id(), content);
                    answer(resp, back, 200, Map.of("ok", true));
                }
                case "delete" -> {
                    if (!mineOrAdmin) { answer(resp, back, 403, null); return; }
                    // admin maže cizí komentář: kopie do koše (vlastní komentář, který smaže autor, se neuchovává)
                    if (ref.userId() != userId) com.github.skeliit.service.Trash.comment(req, kind.code, ref.id());
                    dao.delete(kind, ref.id());
                    answer(resp, back, 200, Map.of("ok", true));
                }
                case "vote" -> {
                    if (!EmailVerification.isVerified(s)) { answer(resp, back, 403, Map.of("error", "verify")); return; }
                    if (!RequestLimiter.tryAcquire("comment-vote", userId, 60, RequestLimiter.MINUTE)) { answer(resp, back, 429, null); return; }
                    int vote = "-1".equals(req.getParameter("vote")) ? -1 : 1;
                    int[] r = dao.vote(kind, ref.id(), userId, vote);
                    answer(resp, back, 200, Map.of("up", r[0], "down", r[1], "my", r[2]));
                }
                case "pin" -> {
                    if (ref.parentId() != null || !(viewer.artist() || viewer.admin())) { answer(resp, back, 403, null); return; }
                    // vic=1: chat premiéry připíná víc zpráv pod sebe; komentáře pod písní dál jen jednu
                    dao.pin(kind, ref, "1".equals(req.getParameter("on")), !"1".equals(req.getParameter("vic")));
                    answer(resp, back, 200, Map.of("pinned", dao.isPinned(kind, ref.id())));
                }
                case "heart" -> {
                    if (!viewer.artist()) { answer(resp, back, 403, null); return; }
                    boolean on = "1".equals(req.getParameter("on"));
                    dao.heart(kind, ref.id(), on);
                    // the author sees it under the bell (taken back while still unread when the heart goes)
                    if (on) notifications.add(ref.userId(), "heart", kind, ref.id(), userId);
                    else notifications.removeUnreadHeart(kind, ref.id());
                    answer(resp, back, 200, Map.of("hearted", dao.isHearted(kind, ref.id())));
                }
                default -> answer(resp, back, 400, null);
            }
        } catch (SQLException e) {
            throw new ServletException(e);
        }
    }

    private void add(HttpServletRequest req, HttpServletResponse resp, HttpSession s, Kind kind, Viewer viewer, String back)
            throws SQLException, IOException {
        String target = req.getParameter("target");
        String content = WebUtils.cleanComment(req.getParameter("content"));
        if (WebUtils.isBot(req)) {
            answer(resp, back, 200, Map.of("ok", true)); // honeypot filled in: pretend it worked, store nothing
            return;
        }
        if (!kind.validTarget(target) || content == null || !dao.targetExists(kind, target)) {
            answer(resp, back, 400, null);
            return;
        }
        if (!EmailVerification.isVerified(s)) {
            answer(resp, back, 403, Map.of("error", "verify"));
            return;
        }
        if (!RequestLimiter.tryAcquire("comment", viewer.userId(), 5, RequestLimiter.MINUTE)) {
            answer(resp, back, 429, null);
            return;
        }
        Integer answering = number(req.getParameter("parent"));
        int id = dao.add(kind, target, viewer.userId(), answering, content);
        notifyReply(kind, target, answering, id, viewer.userId());
        answer(resp, back, 200, Map.of("ok", true, "id", id));
    }

    /**
     * The bell: the author of the comment answered hears about the reply, and so does the author
     * of the thread's first comment when that is someone else (each person once, never yourself).
     */
    private void notifyReply(Kind kind, String target, Integer answering, int replyId, int actorId) throws SQLException {
        if (answering == null || replyId == 0) return;
        Ref answered = dao.find(kind, answering);
        if (answered == null || !answered.target().equals(target)) return;
        java.util.Set<Integer> told = new java.util.HashSet<>();
        told.add(actorId);
        if (told.add(answered.userId())) notifications.add(answered.userId(), "reply", kind, replyId, actorId);
        if (answered.parentId() != null) {
            Ref top = dao.find(kind, answered.parentId());
            if (top != null && told.add(top.userId())) notifications.add(top.userId(), "reply", kind, replyId, actorId);
        }
    }

    /** The signed-in user's role and artist flag come from the database, not the session (they can change). */
    static Viewer viewer(HttpSession s) throws SQLException {   // i pro PremiereLiveServlet (chat premiéry)
        Integer uid = s != null ? (Integer) s.getAttribute("userId") : null;
        if (uid == null) return Viewer.ANONYMOUS;
        try (Connection c = Db.get(); PreparedStatement ps = c.prepareStatement("SELECT role, is_artist FROM users WHERE id = ?")) {
            ps.setInt(1, uid);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next() || "DELETED".equals(rs.getString(1))) return Viewer.ANONYMOUS;
                return new Viewer(uid, "ADMIN".equals(rs.getString(1)), rs.getBoolean(2));
            }
        }
    }

    private static Integer number(String v) {
        return v != null && v.matches("\\d{1,9}") ? Integer.valueOf(v) : null;
    }

    private static void answer(HttpServletResponse resp, String back, int status, Object body) throws IOException {
        if (back != null) {
            resp.sendRedirect(back);
            return;
        }
        write(resp, status, body != null ? body : Map.of("ok", status == 200));
    }

    private static void write(HttpServletResponse resp, int status, Object body) throws IOException {
        resp.setStatus(status);
        resp.setContentType("application/json; charset=UTF-8");
        JSON.writeValue(resp.getWriter(), body);
    }

    /** Titul z CatSmash u jména: název odznaku v jazyce stránky. */
    static void nameTitle(HttpServletRequest req, CommentItem it) {
        if (it.titleKey != null) it.titleName = I18n.getText(req, "pong.badge." + it.titleKey, it.titleKey);
        if (it.mark != null) it.markName = I18n.getText(req, "pong.badge." + it.mark, it.mark);
    }
}
