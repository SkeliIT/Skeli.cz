package com.github.skeliit.web.admin;

import com.github.skeliit.I18n;
import com.github.skeliit.WebUtils;
import com.github.skeliit.dao.LyricDao;
import com.github.skeliit.dao.SongDao;
import com.github.skeliit.filter.CsrfFilter;
import com.github.skeliit.model.Song;
import com.github.skeliit.model.SongLocale;
import com.github.skeliit.service.TranslationService;
import com.github.skeliit.web.site.LyricRouterServlet;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.sql.SQLException;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Song hub in admin: media + per-language lyrics / SEO / meta description.
 * GET  /admin/song?uuid=…
 * POST action=save|save_locale|save_art|save_poster|save_disco_src|link_video|unlink_video|translate_locale
 */
@WebServlet(name = "AdminSongDetailServlet", urlPatterns = { "/admin/song" })
public class AdminSongDetailServlet extends HttpServlet {

    private static final String[] LANGS = { "cs", "en", "de", "uk", "vi" };

    private final SongDao songs = new SongDao();
    private final com.github.skeliit.dao.LyricHelpDao help = new com.github.skeliit.dao.LyricHelpDao();
    private final LyricDao lyrics = new LyricDao();
    private final TranslationService translator = new TranslationService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        if (!isAdmin(req)) { resp.setStatus(403); return; }
        try {
            Song song = resolveSong(req);
            if (song == null) {
                if (req.getParameter("uuid") != null || req.getParameter("id") != null) {
                    resp.sendError(404);
                } else {
                    resp.sendRedirect(req.getContextPath() + "/admin/songs");
                }
                return;
            }
            String uuidParam = req.getParameter("uuid");
            if (uuidParam == null || uuidParam.isBlank()) {
                // jazyk textu a hláška o uložení se nesmí cestou ztratit (dřív se vždy otevřela čeština)
                StringBuilder to = new StringBuilder(req.getContextPath() + "/admin/song?uuid=" + song.uuid);
                for (String p : new String[]{"msg", "tab"}) {
                    String v = req.getParameter(p);
                    if (v != null && v.matches("[a-z_]{1,40}")) to.append('&').append(p).append('=').append(v);
                }
                resp.sendRedirect(to.toString());
                return;
            }
            req.setAttribute("song", song);
            List<com.github.skeliit.model.SongVideo> videos = songs.videosForSong(song.id);
            req.setAttribute("videos", videos);
            // the delete box at the end: a song can go only once its lyrics are gone
            req.setAttribute("lyricLangs", songs.lyricLanguages(song.id));
            req.setAttribute("premiere", new com.github.skeliit.dao.PremiereDao().forSong(song.id));   // premiéra s odpočtem
            req.setAttribute("premiereVideo", new com.github.skeliit.dao.PremiereDao().pendingVideo(song.id));   // neveřejné video čekající na premiéru (jen admin)
            // nouzové vypínače kinosálu (chat, reakce, efekty, kvíz): co je teď vypnuté
            java.util.Map<String, Boolean> pmOff = new java.util.LinkedHashMap<>();
            for (String s : com.github.skeliit.service.PremiereLive.SWITCHES) pmOff.put(s, com.github.skeliit.service.PremiereLive.off(s));
            req.setAttribute("premiereOff", pmOff);
            // „Hledáme pomoc s textem“: je zapnutá, v jakém jazyce, od kdy; a co návštěvníci poslali
            String[] helpWanted = help.wanted(song.id);
            req.setAttribute("helpOn", helpWanted != null);
            req.setAttribute("helpLangCode", helpWanted != null ? helpWanted[0] : "es");
            req.setAttribute("helpFromText", helpWanted != null && !"-1".equals(helpWanted[1])
                    ? Integer.parseInt(helpWanted[1]) / 60 + ":" + String.format("%02d", Integer.parseInt(helpWanted[1]) % 60) : "");
            req.setAttribute("helpSent", help.sent(song.id));
            // Hlavní obrázek písně (dřív „obrázek v Diskografii“): použije se na Hudbě, v Textech i v ikonce Karaoke.
            // Automaticky = ostrý obrázek z klipu, jinak titulní z YouTube; nebo snímek z YouTube, nebo nahraný.
            String newestYt = !videos.isEmpty() ? videos.get(0).youtubeId : null;
            String discoAuto = newestYt == null ? WebUtils.safeUrl(song.previewImageUrl, null)
                    : getServletContext().getResource("/img/disco/" + newestYt + ".webp") != null ? "/img/disco/" + newestYt + ".webp" : "/yt-thumb/" + newestYt + "/maxresdefault.jpg";
            String discoImage = songs.getDiscoImage(song.id);
            // obrázek v řádku Texty: hlavní obrázek, jinak nejnovější klip, jinak náhledová fotka (jako LyricListItem.artUrl)
            String rowArt = WebUtils.safeUrl(discoImage, null) != null ? discoImage
                    : newestYt != null ? "/yt-thumb/" + newestYt + "/hqdefault.jpg"
                    : WebUtils.safeUrl(song.previewImageUrl, null);
            req.setAttribute("rowArt", rowArt);
            req.setAttribute("discoAuto", discoAuto);
            req.setAttribute("discoImage", discoImage);
            req.setAttribute("discoShown", discoImage != null ? discoImage : discoAuto);
            req.setAttribute("discoYt", newestYt);
            req.setAttribute("discoStyle", com.github.skeliit.model.Song.posterStyle(song.posterX, song.posterY, song.posterZoom));
            req.setAttribute("songTitle", com.github.skeliit.model.SongTitle.of(song.name));
            Map<String, SongLocale> locales = buildLocaleMap(song.id);
            req.setAttribute("locales", locales);
            // štítky nahoře: co písni chybí, podle stejných pravidel jako seznam Písní
            com.github.skeliit.model.SongOverview state = new com.github.skeliit.model.SongOverview();
            state.hasVideo = !videos.isEmpty();
            state.collab = song.collab;
            state.appleMusicId = song.appleMusicId;
            state.spotifyId = song.spotifyId;
            state.languages = locales.values().stream().filter(l -> l.words != null && !l.words.isBlank()).map(l -> l.lang).toArray(String[]::new);
            req.setAttribute("missing", state.getMissing());
            // co k písni patří odjinud: poznámka, citáty a videa, na která jde zpívat
            req.setAttribute("songNote", new com.github.skeliit.dao.SongNoteDao().find(song.id));
            req.setAttribute("songQuotes", new com.github.skeliit.dao.QuoteDao().list().stream().filter(q -> q.songId == song.id).toList());
            req.setAttribute("karaoke", AdminKaraokeServlet.clips(getServletContext()).stream().filter(k -> k.songId == song.id).toList());
            req.setAttribute("langs", LANGS);
            req.setAttribute("translatorReady", translator.isConfigured());
            req.setAttribute("translatorName", translator.providerName());
            SongLocale cs = lyrics.findLocale(song.id, "cs");
            String publicPath = cs != null ? cs.publicPath(song.uuid) : song.getPublicPath("cs");
            req.setAttribute("publicSongUrl", WebUtils.baseUrl() + publicPath);
            req.getRequestDispatcher("/WEB-INF/views/admin/song.jsp").forward(req, resp);
        } catch (SQLException e) {
            throw new ServletException(e);
        }
    }

    private Map<String, SongLocale> buildLocaleMap(int songId) throws SQLException {
        Map<String, SongLocale> map = new LinkedHashMap<>();
        for (String lang : LANGS) {
            SongLocale loc = lyrics.findLocale(songId, lang);
            if (loc == null) {
                loc = new SongLocale();
                loc.songId = songId;
                loc.lang = lang;
                loc.words = "";
            }
            map.put(lang, loc);
        }
        return map;
    }

    private Song resolveSong(HttpServletRequest req) throws SQLException {
        String uuid = req.getParameter("uuid");
        if (uuid != null && !uuid.isBlank()) {
            return songs.findByUuid(uuid.trim());
        }
        int id = parseId(req.getParameter("id"));
        return id > 0 ? songs.findById(id) : null;
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        if (!isAdmin(req)) { resp.setStatus(403); return; }
        if (!CsrfFilter.isValid(req)) {
            resp.setStatus(403);
            resp.getWriter().write("CSRF");
            return;
        }
        int id = parseId(req.getParameter("id"));
        if (id <= 0) {
            resp.sendRedirect(req.getContextPath() + "/admin/songs");
            return;
        }
        String action = req.getParameter("action");
        if (action == null) action = "save";
        try {
            Song song = songs.findById(id);
            if (song == null) {
                resp.sendError(404);
                return;
            }
            String hub = req.getContextPath() + "/admin/song?uuid=" + song.uuid;
            switch (action) {
                case "link_video" -> {
                    String yt = normalizeYoutubeId(req.getParameter("youtube_id"));
                    if (yt == null) {
                        resp.sendRedirect(hub + "&msg=bad_youtube");
                        return;
                    }
                    songs.linkVideo(yt, id, req.getParameter("title"));
                    resp.sendRedirect(hub + "&msg=video_linked");
                }
                case "unlink_video" -> {
                    String yt = normalizeYoutubeId(req.getParameter("youtube_id"));
                    if (yt != null) songs.unlinkVideo(yt, id);
                    resp.sendRedirect(hub + "&msg=video_unlinked");
                }
                case "save_help" -> {
                    // karta pod textem, která žádá návštěvníky o chybějící kus (kód jazyka, od min:s)
                    String lang = String.valueOf(req.getParameter("help_lang")).trim().toLowerCase();
                    if (!lang.matches("[a-z]{2,3}")) lang = null;
                    help.setWanted(id, "on".equals(req.getParameter("help_on")), lang, minutesSeconds(req.getParameter("help_from")));
                    resp.sendRedirect(hub + "&msg=help_saved#lyric-help");
                }
                case "delete_help" -> {
                    // text od návštěvníka je přečtený a hotový: smaže se z databáze
                    int hid = parseId(req.getParameter("help_id"));
                    if (hid > 0) help.delete(hid);
                    resp.sendRedirect(hub + "&msg=help_deleted#lyric-help");
                }
                case "save_release" -> {
                    // premiéra: datum a čas z pole v adminu (pražský čas) → milisekundy
                    try {
                        java.time.LocalDateTime local = java.time.LocalDateTime.parse(String.valueOf(req.getParameter("release_at")));
                        long at = local.atZone(java.time.ZoneId.of("Europe/Prague")).toInstant().toEpochMilli();
                        new com.github.skeliit.dao.PremiereDao().set(id, at, req.getParameter("release_kind"));
                        resp.sendRedirect(hub + "&msg=release_saved#premiere");
                    } catch (java.time.format.DateTimeParseException e) {
                        resp.sendRedirect(hub + "&msg=bad_release#premiere");
                    }
                }
                case "premiere_video" -> {
                    // neveřejné video k premiéře: do videos se přesune samo v čas premiéry (job/PremiereJob)
                    String yt = AdminVideoServlet.youtubeId(req.getParameter("youtube"));
                    new com.github.skeliit.dao.PremiereDao().setVideo(id, yt);
                    resp.sendRedirect(hub + "&msg=" + (yt == null ? "premiere_video_cleared" : "premiere_video_saved") + "#premiere");
                }
                case "premiere_switch" -> {
                    // nouzový vypínač kinosálu (co = chat / reakce / efekty / kviz, nebo vse = nouzový režim); platí hned,
                    // prohlížeče diváků se ho dozví při dalším dotazu (3–5 s). Odpočet, sál a klip běží vždy dál.
                    String co = String.valueOf(req.getParameter("co"));
                    boolean vyp = "1".equals(req.getParameter("vyp"));
                    for (String s : com.github.skeliit.service.PremiereLive.SWITCHES) {
                        if ("vse".equals(co) || s.equals(co)) com.github.skeliit.service.PremiereLive.setOff(s, vyp);
                    }
                    resp.sendRedirect(hub + "&msg=switch_saved#premiere-vypinace");
                }
                case "clear_release" -> {
                    new com.github.skeliit.dao.PremiereDao().set(id, null, null);
                    resp.sendRedirect(hub + "&msg=release_cleared#premiere");
                }
                case "delete_text" -> {
                    // text v jednom jazyce pryč (s komentáři pod ním); nejdřív kopie do koše
                    String lang = String.valueOf(req.getParameter("lang"));
                    if (java.util.Arrays.asList(LANGS).contains(lang)) {
                        com.github.skeliit.service.Trash.lyrics(req, id, lang);
                        lyrics.saveWords(id, lang, null);
                    }
                    resp.sendRedirect(hub + "&msg=text_deleted&tab=" + lang + "#texty");
                }
                case "delete_video" -> {
                    // off the whole site, and the YouTube sync won't bring it back
                    String yt = normalizeYoutubeId(req.getParameter("youtube_id"));
                    if (yt != null) { com.github.skeliit.service.Trash.video(req, yt); songs.deleteVideo(yt); }   // nejdřív kopie do koše
                    resp.sendRedirect(hub + "&msg=video_deleted");
                }
                case "delete_song" -> {
                    // only with the box ticked (the form asks), and only a song without lyrics (the text is deleted
                    // on its own in the lyrics editor, never with the song by mistake)
                    if (!"ANO".equals(req.getParameter("confirm"))) {
                        resp.sendRedirect(hub + "&msg=confirm_delete");
                        return;
                    }
                    if (songs.lyricLanguages(id) == 0) com.github.skeliit.service.Trash.song(req, id);   // kopie do koše (smazat jde jen bez textu)
                    if (!songs.deleteSong(id)) {
                        resp.sendRedirect(hub + "&msg=has_lyrics");
                        return;
                    }
                    resp.sendRedirect(req.getContextPath() + "/admin/songs?deleted=1");
                }
                case "save_art" -> {
                    if ("1".equals(req.getParameter("auto"))) {
                        songs.updateArt(id, null, null, null);
                    } else {
                        Double x = parseDouble(req.getParameter("art_x"));
                        Double y = parseDouble(req.getParameter("art_y"));
                        Double zoom = parseDouble(req.getParameter("art_zoom"));
                        if (x == null || y == null || zoom == null) {
                            resp.sendRedirect(hub + "&msg=bad_art#row-art");
                            return;
                        }
                        songs.updateArt(id, Song.clamp(x, -400, 400), Song.clamp(y, -200, 300), Song.clamp(zoom, 0.25, 3));
                    }
                    resp.sendRedirect(hub + "&msg=art_saved#row-art");
                }
                case "save_disco_src" -> {   // zdroj obrázku v Diskografii (prázdný = automaticky)
                    String src = req.getParameter("src");
                    if (src == null || src.isBlank()) songs.updateDiscoImage(id, null);
                    else if (src.matches("/yt-thumb/[A-Za-z0-9_-]{6,20}/(maxresdefault|maxres[123]|hq[123]|hqdefault|sddefault)\\.jpg")
                            || src.matches("/uploads/song-previews/disco-\\d+\\.jpg(\\?v=\\d+)?")
                            || src.matches("/img/disco/[A-Za-z0-9_-]{6,20}\\.webp")) songs.updateDiscoImage(id, src);
                    else { resp.sendRedirect(hub + "&msg=bad_art#disco-art"); return; }
                    resp.sendRedirect(hub + "&msg=disco_saved#disco-art");
                }
                case "save_poster" -> {
                    if ("1".equals(req.getParameter("auto"))) {
                        songs.updatePoster(id, null, null, null);
                    } else {
                        Double x = parseDouble(req.getParameter("poster_x"));
                        Double y = parseDouble(req.getParameter("poster_y"));
                        Double zoom = parseDouble(req.getParameter("poster_zoom"));
                        if (x == null || y == null || zoom == null) {
                            resp.sendRedirect(hub + "&msg=bad_art#poster-art");
                            return;
                        }
                        songs.updatePoster(id, Song.clamp(x, 0, 100), Song.clamp(y, 0, 100), Song.clamp(zoom, 0.4, 3));   // pod 1 = zmenšený obrázek, okraje vyplní rozmazaná kopie
                    }
                    resp.sendRedirect(hub + "&msg=poster_saved#disco-art");
                }
                case "save_locale" -> {
                    String lang = I18n.safeLang(req.getParameter("lang"));
                    // stejné čištění jako dřív v editoru textů: konce řádků, mezery na konci řádků, okraje
                    String words = AdminLyricsServlet.cleanWords(req.getParameter("words"));
                    if (words == null) {
                        // prázdný text = smazání toho jazyka (kopie do koše)
                        if (lyrics.getWords(id, lang) != null) {
                            com.github.skeliit.service.Trash.lyrics(req, id, lang);
                            lyrics.saveWords(id, lang, null);
                            resp.sendRedirect(hub + "&msg=text_deleted&tab=" + lang + "#texty");
                        } else {
                            resp.sendRedirect(hub + "&tab=" + lang + "#texty");
                        }
                        return;
                    }
                    if (words.length() > 20_000) words = words.substring(0, 20_000);
                    String seoSlug = normalizeSeoSlug(req.getParameter("seo_slug"));
                    if (seoSlug != null && seoSlug.isEmpty()) {
                        resp.sendRedirect(hub + "&msg=bad_seo_slug&tab=" + lang);
                        return;
                    }
                    SongLocale existing = lyrics.findLocale(id, lang);
                    int exceptId = existing != null ? existing.id : 0;
                    if (seoSlug != null && lyrics.isSeoSlugTaken(seoSlug, lang, exceptId)) {
                        resp.sendRedirect(hub + "&msg=seo_slug_taken&tab=" + lang);
                        return;
                    }
                    String meta = req.getParameter("meta_description");
                    if (meta != null && meta.length() > 320) meta = meta.substring(0, 320);
                    lyrics.upsertLocale(id, lang, words, seoSlug, meta);
                    // Keep legacy songs.seo_slug in sync for Czech
                    if ("cs".equals(lang)) {
                        songs.updateBasics(id, song.name, song.year, song.appleMusicId, song.spotifyId, seoSlug);
                    }
                    resp.sendRedirect(hub + "&msg=locale_saved&tab=" + lang + "#texty");
                }
                case "translate_locale" -> {
                    String lang = I18n.safeLang(req.getParameter("lang"));
                    if ("cs".equals(lang)) {
                        resp.sendRedirect(hub + "&msg=bad_translate&tab=" + lang);
                        return;
                    }
                    if (!translator.isConfigured()) {
                        resp.sendRedirect(hub + "&msg=no_translator&tab=" + lang);
                        return;
                    }
                    SongLocale cs = lyrics.findLocale(id, "cs");
                    if (cs == null || cs.words == null || cs.words.isBlank()) {
                        resp.sendRedirect(hub + "&msg=no_cs_source&tab=" + lang);
                        return;
                    }
                    try {
                        String translated = translator.translateMultiline(cs.words, "cs", lang);
                        String metaSrc = cs.metaDescription;
                        if (metaSrc == null || metaSrc.isBlank()) {
                            metaSrc = LyricRouterServlet.firstLines(cs.words, 160);
                        }
                        String metaTr = translator.translate(metaSrc, "cs", lang);
                        if (metaTr != null && metaTr.length() > 320) metaTr = metaTr.substring(0, 320);
                        String slugHint = translator.translate(
                                cs.seoSlug != null && !cs.seoSlug.isBlank() ? cs.seoSlug.replace('-', ' ') : song.name,
                                "cs", lang);
                        String seoSlug = normalizeSeoSlug(slugHint);
                        if (seoSlug != null && seoSlug.isEmpty()) seoSlug = null;
                        SongLocale existing = lyrics.findLocale(id, lang);
                        int exceptId = existing != null ? existing.id : 0;
                        if (seoSlug != null && lyrics.isSeoSlugTaken(seoSlug, lang, exceptId)) {
                            seoSlug = seoSlug + "-" + lang;
                        }
                        String words = translated;
                        if (existing != null && existing.words != null && !existing.words.isBlank()
                                && !"1".equals(req.getParameter("overwrite"))) {
                            // keep existing words unless overwrite
                            words = existing.words;
                            if (existing.seoSlug != null && !existing.seoSlug.isBlank()) seoSlug = existing.seoSlug;
                            if (existing.metaDescription != null && !existing.metaDescription.isBlank()) {
                                metaTr = existing.metaDescription;
                            }
                        }
                        lyrics.upsertLocale(id, lang, words, seoSlug, metaTr);
                        resp.sendRedirect(hub + "&msg=translated&tab=" + lang);
                    } catch (TranslationService.NotConfiguredException e) {
                        resp.sendRedirect(hub + "&msg=no_translator&tab=" + lang);
                    } catch (Exception e) {
                        resp.sendRedirect(hub + "&msg=translate_failed&tab=" + lang);
                    }
                }
                default -> {
                    String name = req.getParameter("name");
                    if (name == null || name.isBlank()) {
                        resp.sendRedirect(hub + "&msg=bad_name");
                        return;
                    }
                    Integer year = null;
                    String yearStr = req.getParameter("year");
                    if (yearStr != null && !yearStr.isBlank()) {
                        try { year = Integer.parseInt(yearStr.trim()); } catch (NumberFormatException ignore) {}
                    }
                    SongLocale cs = lyrics.findLocale(id, "cs");
                    String seoKeep = cs != null ? cs.seoSlug : song.seoSlug;
                    // formulář „Píseň“ posílá jen název a rok: chybějící pole = ponechat (dřív se tím smazala ID Spotify a Apple Music)
                    String appleRaw = req.getParameter("apple_music_id"), spotifyRaw = req.getParameter("spotify_id");
                    songs.updateBasics(id, name.trim(), year,
                            appleRaw == null ? song.appleMusicId : appleMusicId(appleRaw),
                            spotifyRaw == null ? song.spotifyId : spotifyId(spotifyRaw),
                            seoKeep);
                    // přepínač Spolupráce je jen ve formuláři „Píseň“ (nezaškrtnuté pole prohlížeč nepošle)
                    if (req.getParameter("collab_form") != null) songs.updateCollab(id, req.getParameter("collab") != null);
                    resp.sendRedirect(hub + "&msg=saved");
                }
            }
        } catch (SQLException e) {
            throw new ServletException(e);
        }
    }

    private static boolean isAdmin(HttpServletRequest req) {
        Object role = req.getSession().getAttribute("role");
        return role != null && "ADMIN".equals(role.toString());
    }

    private static int parseId(String s) {
        try { return Integer.parseInt(s); } catch (Exception e) { return -1; }
    }

    /** A Spotify track ID, from the ID itself or a share link (open.spotify.com/…/track/ID?si=…, spotify:track:ID). */
    static String spotifyId(String raw) {
        if (raw == null) return null;
        String s = raw.trim();
        java.util.regex.Matcher m = java.util.regex.Pattern.compile("track[/:]([A-Za-z0-9]{22})(?![A-Za-z0-9])").matcher(s);
        return m.find() ? m.group(1) : s;
    }

    /** An Apple Music song ID, from the ID itself or a link (…/song/name/ID or …/album/name/…?i=ID). */
    static String appleMusicId(String raw) {
        if (raw == null) return null;
        String s = raw.trim();
        java.util.regex.Matcher m = java.util.regex.Pattern.compile("[?&]i=([0-9]{1,20})").matcher(s);
        if (m.find()) return m.group(1);
        m = java.util.regex.Pattern.compile("([0-9]{6,20})(?![0-9])(?!.*[0-9]{6,})").matcher(s);
        return m.find() ? m.group(1) : s;
    }

    private static Double parseDouble(String s) {
        try {
            double v = Double.parseDouble(s.trim());
            return Double.isFinite(v) ? v : null;
        } catch (Exception e) {
            return null;
        }
    }

    static String normalizeYoutubeId(String raw) {
        if (raw == null) return null;
        String s = raw.trim();
        if (s.matches("[A-Za-z0-9_-]{11}")) return s;
        java.util.regex.Matcher m = java.util.regex.Pattern
                .compile("(?:youtu\\.be/|v=|shorts/)([A-Za-z0-9_-]{11})")
                .matcher(s);
        return m.find() ? m.group(1) : null;
    }

    /** Blank → null (clear). Invalid non-blank → empty string. */
    static String normalizeSeoSlug(String raw) {
        if (raw == null || raw.isBlank()) return null;
        String slug = WebUtils.slugify(raw.trim());
        if (slug.isEmpty() || slug.length() > 120) return "";
        if (slug.matches("(?i)[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}")) return "";
        return slug;
    }

    /** „2:15“ nebo „135“ → 135 vteřin; cokoli jiného → null. */
    static Integer minutesSeconds(String v) {
        if (v == null) return null;
        v = v.trim();
        java.util.regex.Matcher m = java.util.regex.Pattern.compile("(\\d{1,3}):([0-5]\\d)").matcher(v);
        if (m.matches()) return Integer.parseInt(m.group(1)) * 60 + Integer.parseInt(m.group(2));
        return v.matches("\\d{1,5}") ? Integer.valueOf(v) : null;
    }
}
