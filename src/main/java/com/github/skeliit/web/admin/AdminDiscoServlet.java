package com.github.skeliit.web.admin;

import com.github.skeliit.dao.SongDao;
import com.github.skeliit.model.DiscoItem;
import com.github.skeliit.model.DiscoPicture;
import com.github.skeliit.model.KaraokeSong;
import com.github.skeliit.model.LyricListItem;
import com.github.skeliit.web.site.KaraokeCinemaServlet;
import jakarta.servlet.ServletContext;
import jakarta.servlet.ServletContext;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * Admin → Hudba → Obrázky písní: všechny písně pohromadě a u každé její obrázek na všech místech webu –
 * karta na Hudbě (stejný výběr jako music.jsp), řádek v Textech a ikonka v Karaoke. Ťuknutí otevře úpravu
 * u písně (záložka Obrázky). Přístup hlídá AdminFilter.
 */
@WebServlet(name = "AdminDiscoServlet", urlPatterns = {"/admin/disco"})
public class AdminDiscoServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        try {
            req.setAttribute("cards", pictures(getServletContext()));
        } catch (SQLException e) {
            throw new ServletException(e);
        }
        req.getRequestDispatcher("/WEB-INF/views/admin/disco.jsp").forward(req, resp);
    }

    /** Hlavní obrázek písně podle čísla písně – malý náhled v seznamech adminu (Písně, Texty, Poznámky, Citáty). */
    public static Map<Integer, String> thumbs(ServletContext ctx) throws SQLException, IOException {
        Map<Integer, String> out = new HashMap<>();
        for (DiscoPicture p : pictures(ctx)) if (p.src != null && !p.src.isBlank()) out.put(p.id, p.src);
        return out;
    }

    /**
     * Obrázky všech písní na všech místech webu (karta na Hudbě, řádek v Textech, ikonka v Karaoke) –
     * jeden výpočet pro tento přehled i pro seznam Písní (AdminSongsServlet), ať ukazují totéž.
     */
    public static List<DiscoPicture> pictures(ServletContext ctx) throws SQLException, IOException {
        List<DiscoPicture> cards = new ArrayList<>();
        SongDao songs = new SongDao();
        Map<Integer, String[]> picked = songs.discoPictures();
        Set<String> sharp = ctx.getResourcePaths("/img/disco/");
        if (sharp == null) sharp = Set.of();
        Map<Integer, LyricListItem> texty = new HashMap<>();
        for (LyricListItem row : songs.withLyrics("cs")) texty.put(row.songId, row);
        Map<String, KaraokeSong> karaoke = new HashMap<>();
        for (KaraokeSong k : KaraokeCinemaServlet.playable(ctx)) karaoke.put(k.uuid, k);
        for (DiscoItem d : songs.discography("cs")) {
            if (!d.song) continue;   // video bez písně se upravit nedá (nemá řádek v songs)
            DiscoPicture p = new DiscoPicture();
            p.id = d.id;
            p.name = d.name;
            p.year = d.year;
            p.collab = d.collab;
            String[] pick = picked.get(d.id);
            if (pick != null && pick[0] != null) {
                p.src = pick[0];
                p.own = true;
            } else if (d.youtubeId != null) {
                p.src = sharp.contains("/img/disco/" + d.youtubeId + ".webp")
                        ? "/img/disco/" + d.youtubeId + ".webp" : "/yt-thumb/" + d.youtubeId + "/mqdefault.jpg";
            } else {
                p.src = d.previewUrl();
            }
            if (pick != null) p.style = pick[1];
            p.uuid = d.uuid;
            // řádek v Textech: stejný obrázek a posun jako texty.jsp (LyricListItem.artUrl / artStyle)
            LyricListItem row = texty.get(d.id);
            if (row != null) {
                p.inTexty = true;
                p.textySrc = row.artUrl();
                p.textyStyle = row.artStyle;
            }
            // ikonka v Karaoke: jen písně, které jdou opravdu zazpívat (stejný výběr jako stránka Karaoke)
            KaraokeSong k = d.uuid == null ? null : karaoke.get(d.uuid);
            if (k != null) {
                p.karSrc = k.getThumb();
                p.karMain = k.isPlaced();
                if (k.isPlaced()) p.karStyle = k.posterStyle;
            }
            cards.add(p);
        }
        return cards;
    }
}
