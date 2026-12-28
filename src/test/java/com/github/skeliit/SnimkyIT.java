package com.github.skeliit;

import org.junit.jupiter.api.Assumptions;
import org.junit.jupiter.api.Test;
import org.openqa.selenium.JavascriptExecutor;
import org.openqa.selenium.chrome.ChromeDriver;

import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.Base64;
import java.util.Map;

/**
 * Snímky stránek pro kontrolu vzhledu (hlavně na GitHubu, .github/workflows/ui-testy.yml, ať se nezatěžuje Skeliho PC):
 * -Dpages=about.jsp,donate.jsp (bez úvodního lomítka) → target/shots/snimky/<stránka>-<tmavý|světlý>-<šířka>.png,
 * telefon 390 px a PC 1440 px, tmavý i světlý režim; -Dfull=true celá stránka; -Dslide=3 vynutí fotku pozadí
 * (1 skull, 2 mic, 3 square, 4 walker). Bez -Dpages se test přeskočí (při spuštění všech *IT nic nefotí).
 * uzivatel.jsp nebo nastaveni.jsp v seznamu = test se přihlásí jako nový testovací uživatel (např. uzivatel.jsp?look=komiks).
 */
class SnimkyIT extends UiTestSupport {
    @Test
    void snimky() throws Exception {
        String pages = System.getProperty("pages", "").trim();
        Assumptions.assumeTrue(!pages.isEmpty(), "bez -Dpages se nefotí");
        Path out = Paths.get("target/shots/snimky");
        Files.createDirectories(out);
        String slide = System.getProperty("slide", "");
        boolean full = Boolean.getBoolean("full");
        JavascriptExecutor js = (JavascriptExecutor) driver;
        // vlastní profil a Nastavení jsou jen pro přihlášené: založit testovacího uživatele (po testu se smaže i s komentáři)
        // a dát mu pár komentářů a srdcí, ať jsou na profilu vidět štítky s čísly (štítek s nulou se schovává)
        if (pages.contains("uzivatel.jsp") || pages.contains("nastaveni.jsp")) {
            String u = "snimky" + uniq();
            int uid = insertUser(u, "USER");
            try {
                int lyric = queryInt("SELECT MIN(id) FROM lyrics");
                for (int i = 0; i < 12; i++)
                    update("INSERT INTO comments (lyric_id, user_id, content, hearted_at) VALUES (?, ?, ?, " + (i < 3 ? "NOW()" : "NULL") + ")",
                            lyric, uid, "Komentář pro snímek " + i);
                update("INSERT INTO user_profiles (user_id, bio) VALUES (?, ?)", uid, "Rap, beaty a noční procházky. Kevina jsem porazil na Naštvaného.");
            } catch (Exception e) { System.out.println("Snímky: data pro profil se nepovedla (" + e.getMessage() + "), fotím bez nich"); }
            login(u, PASSWORD);
        }
        // stránky adminu (admin.jsp?days=7, admin/stats…): zkušební admin; na GitHubu i vymyšlené návštěvy, ať jsou grafy plné
        if (pages.contains("admin")) {
            String u = "snimkyadm" + uniq();
            insertUser(u, "ADMIN");
            if ("true".equals(System.getenv("GITHUB_ACTIONS"))) {
                update("INSERT INTO videos (youtube_id, title, published_at) VALUES ('snimky00001', 'Zkušební video bez písně OFFICIAL VIDEO', NOW()) ON DUPLICATE KEY UPDATE title = title");
                update("INSERT IGNORE INTO song_notes (song_id, text_cs, show_song, show_music) SELECT id, 'Videoklip už brzy na YouTube', 1, 1 FROM songs ORDER BY id LIMIT 2");
                update("UPDATE songs SET release_at = (UNIX_TIMESTAMP() + 5 * 86400) * 1000, release_kind = 'clip' ORDER BY id LIMIT 1");   // záložka Premiéra u písně
                for (int d = 0; d < 60; d++) {
                    int n = 30 + (59 - d) / 2 + (d * 7) % 13;
                    update("REPLACE INTO site_stats_daily (day, pageviews, visitors) VALUES (CURDATE() - INTERVAL ? DAY, ?, ?)", d, n * 3, n);
                    for (int h = 8; h < 23; h += 3) update("REPLACE INTO visit_origins (day, hour, source, device, lang, visits) VALUES (CURDATE() - INTERVAL ? DAY, ?, ?, 'mobil', 'cs', ?)",
                            d, h, new String[]{"instagram", "primo", "youtube", "google", "facebook"}[(h - 8) / 3], 2 + (h * 5 + d) % 9);
                    update("REPLACE INTO outbound_clicks (day, target, page_kind, clicks) VALUES (CURDATE() - INTERVAL ? DAY, ?, 'song', ?)", d, d % 3 == 0 ? "youtube" : "spotify", 3 + d % 5);
                    update("REPLACE INTO play_daily (day, kind, item, plays) SELECT CURDATE() - INTERVAL ? DAY, 'lyric', uuid, 1 + (id * 7 + ?) % 9 FROM songs WHERE uuid IS NOT NULL", d, d);
                }
            }
            login(u, PASSWORD);
        }
        try {
        if (pages.contains("music.jsp") && "true".equals(System.getenv("GITHUB_ACTIONS"))) {   // komentáře pod videem a záznam z premiéry
            int uid = insertUser("snimkykom" + uniq(), "USER");
            String yt = queryString("SELECT v.youtube_id FROM videos v JOIN songs s ON s.id = v.song_id ORDER BY v.published_at DESC LIMIT 1");
            for (int i = 0; i < 6; i++) update("INSERT INTO video_comments (user_id, youtube_id, content, premiere) VALUES (?, ?, ?, ?)", uid, yt, "Zkušební komentář " + i, i < 2 ? 0 : 1);
        }
        for (String raw : pages.split(",")) {
            String page = "/" + raw.trim().replaceAll("^/+", "");
            for (String theme : new String[]{"dark", "light"}) {
                for (int w : new int[]{390, 1440}) {
                    ((ChromeDriver) driver).executeCdpCommand("Emulation.setDeviceMetricsOverride",
                            Map.of("width", w, "height", page.contains("admin") ? (w < 500 ? 2300 : 1500) : w < 500 ? 844 : 900, "deviceScaleFactor", 1, "mobile", w < 500));
                    driver.get(BASE_URL + "/");
                    js.executeScript("localStorage.setItem('theme', arguments[0]); localStorage.setItem('cookieConsent','true');"
                            + " if (arguments[1]) sessionStorage.setItem('bgSlide', JSON.stringify({ step: +arguments[1], at: Date.now(), theme: arguments[0] }));",
                            theme, slide);
                    driver.get(BASE_URL + page);
                    Thread.sleep(3000);
                    Map<String, Object> s = ((ChromeDriver) driver).executeCdpCommand("Page.captureScreenshot",
                            Map.of("captureBeyondViewport", full, "fromSurface", true));
                    String name = page.replaceAll("^/", "").replaceAll("[^A-Za-z0-9]+", "-") + "-" + (theme.equals("dark") ? "tmavy" : "svetly") + "-" + w + ".png";
                    Files.write(out.resolve(name), Base64.getDecoder().decode((String) s.get("data")));
                }
            }
        }
        } finally {   // vymyšlená premiéra by jinak pletla PremiereIT ve stejném běhu
            if (pages.contains("admin") && "true".equals(System.getenv("GITHUB_ACTIONS"))) update("UPDATE songs SET release_at = NULL, release_kind = NULL ORDER BY id LIMIT 1");
        }
    }
}
