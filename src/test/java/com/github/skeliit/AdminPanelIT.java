package com.github.skeliit;

import org.junit.jupiter.api.*;
import org.openqa.selenium.By;
import org.openqa.selenium.JavascriptExecutor;
import org.openqa.selenium.WebElement;
import org.openqa.selenium.support.ui.Select;

import java.sql.SQLException;

import static org.junit.jupiter.api.Assertions.*;

/**
 * Exercises the admin section as a logged-in ADMIN: dashboard, user management,
 * comment moderation, newsletter subscribers, video editing and the songs overview.
 * The admin account is registered through the UI, promoted in the DB and deleted afterwards.
 * Requires a running local instance and MariaDB, see {@link UiTestSupport}.
 */
public class AdminPanelIT extends UiTestSupport {
    private String adminName;

    @BeforeEach
    void loginAsAdmin() throws SQLException {
        adminName = "ad" + uniq();
        int id = registerAndLogin(adminName);
        update("UPDATE users SET role='ADMIN' WHERE id=?", id);
        // role is stored in the session at login time, so log in again to pick it up
        logout();
        login(adminName, PASSWORD);
    }

    @Test
    @DisplayName("Admin sees the Admin link in the nav and the dashboard loads")
    void dashboardIsReachableFromNav() throws Exception {
        driver.get(BASE_URL + "/index.jsp");
        WebElement adminLink = driver.findElement(By.cssSelector("a.admin[href$='/admin.jsp']"));
        jsClick(adminLink);
        waitReady();

        assertTrue(driver.getCurrentUrl().endsWith("/admin.jsp"), "got: " + driver.getCurrentUrl());
        assertTrue(driver.findElement(By.cssSelector(".admin-head h2")).getText().toLowerCase().contains(adminName.toLowerCase()), "pozdrav se jménem");
        assertFalse(driver.findElements(By.cssSelector(".admin-side a.active[href='/admin.jsp']")).isEmpty(), "the side menu marks the dashboard");
        assertEquals(6, driver.findElements(By.cssSelector(".admin-side > a")).size(), "menu má šest oddílů");
        assertFalse(driver.findElements(By.cssSelector("a[href='/admin/comments']")).isEmpty(), "the dashboard links to the comments");
    }

    @Test
    @DisplayName("All admin pages return 200 for an admin")
    void adminPagesLoad() throws Exception {
        for (String path : new String[]{"/admin.jsp", "/admin_users.jsp", "/admin/songs", "/admin/newsletter", "/admin/comments", "/admin/track", "/admin/quotes", "/admin/stats", "/admin/system"}) {
            assertEquals(200, httpStatus(path), "ADMIN GET " + path);
        }

        driver.get(BASE_URL + "/admin/songs");
        assertFalse(driver.findElements(By.cssSelector(".am-list .am-row")).isEmpty(), "seznam písní");
    }

    @Test
    @DisplayName("Písně: hledání bez háčků a filtr Něco chybí, nic nepřetéká")
    void songListFilters() throws Exception {
        String name = "IT Žlutá písnička " + uniq();
        update("INSERT INTO songs (uuid, name, year) VALUES (UUID(), ?, 2026)", name);
        try {
            driver.get(BASE_URL + "/admin/songs");
            waitReady();
            org.openqa.selenium.JavascriptExecutor js = (org.openqa.selenium.JavascriptExecutor) driver;
            String visible = "return [].slice.call(document.querySelectorAll('.am-list .am-row')).filter(function (r) { return !r.hidden; }).map(function (r) { return r.dataset.name; })";
            WebElement search = driver.findElement(By.id("amSearch"));
            search.sendKeys(name.replace("Žlutá písnička", "zluta pisnicka"));
            assertEquals(java.util.List.of(name), js.executeScript(visible), "hledání najde jen ji");
            search.clear();
            search.sendKeys(" ");
            search.clear();
            jsClick(driver.findElement(By.cssSelector("#amFilter [data-f=done]")));
            js.executeScript("var i = document.getElementById('amSearch'); i.value = ''; i.dispatchEvent(new Event('input'))");
            assertFalse(((java.util.List<?>) js.executeScript(visible)).contains(name), "bez textu a videa není hotová");
            jsClick(driver.findElement(By.cssSelector("#amFilter [data-f=lack]")));
            assertTrue(((java.util.List<?>) js.executeScript(visible)).contains(name), "je mezi Něco chybí");
        } finally {
            update("DELETE FROM songs WHERE name=?", name);
        }
    }

    @Test
    @DisplayName("User list shows the admin; admin can promote and demote another user")
    void changeUserRole() throws Exception {
        String targetName = "at" + uniq();
        int targetId = insertUser(targetName, "USER");

        driver.get(BASE_URL + "/admin_users.jsp");
        assertTrue(bodyText().contains(adminName), "admin should be listed in the user table");

        setRole(targetName, "ADMIN");
        assertEquals("ADMIN", queryString("SELECT role FROM users WHERE id=?", targetId));

        setRole(targetName, "USER");
        assertEquals("USER", queryString("SELECT role FROM users WHERE id=?", targetId));
    }

    @Test
    @DisplayName("Admin can delete a user from the user list (after confirming)")
    void deleteUser() throws Exception {
        String targetName = "at" + uniq();
        int targetId = insertUser(targetName, "USER");
        // komentář ke klipu a hlas nemají cizí klíč na uživatele: musí zmizet taky
        String yt = queryString("SELECT youtube_id FROM videos LIMIT 1");
        update("INSERT INTO video_comments (user_id, youtube_id, content) VALUES (?, ?, 'spam')", targetId, yt);
        int commentId = Integer.parseInt(queryString("SELECT MAX(id) FROM video_comments WHERE user_id=?", targetId));
        update("INSERT INTO video_comment_votes (comment_id, user_id, vote) VALUES (?, ?, 1)", commentId, targetId);

        driver.get(BASE_URL + "/admin_users.jsp");
        WebElement deleteBtn = userRow(targetName).findElement(By.cssSelector("input[name=action][value=delete]"))
                .findElement(By.xpath("./ancestor::form//button"));
        clickAndWaitReload(deleteBtn, true);

        assertFalse(exists("SELECT 1 FROM users WHERE id=?", targetId), "user should be deleted");
        assertFalse(bodyText().contains(targetName), "deleted user must disappear from the list");
        assertFalse(exists("SELECT 1 FROM video_comments WHERE user_id=?", targetId), "komentáře ke klipům jsou pryč");
        assertFalse(exists("SELECT 1 FROM video_comment_votes WHERE user_id=?", targetId), "hlasy jsou pryč");
    }

    @Test
    @DisplayName("Admin odebere cizí fotku a záhlaví, soubory zmizí z disku")
    void removeOffensiveImages() throws Exception {
        String targetName = "ai" + uniq();
        int targetId = insertUser(targetName, "USER");
        java.util.Map<String, java.io.File> files = new java.util.HashMap<>();
        for (String folder : new String[] { "avatars", "covers" }) {
            String name = com.github.skeliit.service.ProfileImages.randomName("jpg");
            java.io.File dir = new java.io.File("src/main/webapp/uploads/" + folder);
            dir.mkdirs();
            java.io.File f = new java.io.File(dir, name);
            javax.imageio.ImageIO.write(new java.awt.image.BufferedImage(30, 30, java.awt.image.BufferedImage.TYPE_INT_RGB), "jpg", f);
            f.deleteOnExit();
            files.put(folder, f);
            update("UPDATE users SET " + (folder.equals("avatars") ? "avatar_url" : "cover_url") + "=? WHERE id=?", "/uploads/" + folder + "/" + name, targetId);
        }
        driver.get(BASE_URL + "/admin_users.jsp");
        clickAndWaitReload(userRow(targetName).findElement(By.cssSelector("input[name=action][value=remove_cover]"))
                .findElement(By.xpath("./ancestor::form//button")), true);
        assertNull(queryString("SELECT cover_url FROM users WHERE id=?", targetId));
        assertFalse(files.get("covers").exists(), "soubor záhlaví je pryč");
        clickAndWaitReload(userRow(targetName).findElement(By.cssSelector("input[name=action][value=remove_avatar]"))
                .findElement(By.xpath("./ancestor::form//button")), true);
        assertNull(queryString("SELECT avatar_url FROM users WHERE id=?", targetId));
        assertFalse(files.get("avatars").exists(), "soubor fotky je pryč");
    }

    @Test
    @DisplayName("Admin nesmaže sám sebe a poslední admin zůstane")
    void adminCannotRemoveHimself() throws Exception {
        driver.get(BASE_URL + "/admin_users.jsp");
        clickAndWaitReload(userRow(adminName).findElement(By.cssSelector("input[name=action][value=delete]"))
                .findElement(By.xpath("./ancestor::form//button")), true);
        assertTrue(driver.getCurrentUrl().contains("msg=self"), driver.getCurrentUrl());
        assertTrue(bodyText().contains(adminName), "účet zůstal");
    }

    @Test
    @DisplayName("Zkušební ukázka Kevina není pro návštěvníky")
    void kevinSampleIsAdminOnly() throws Exception {
        driver.get(BASE_URL + "/kevin-ukazka.jsp");
        waitReady();
        assertFalse(driver.findElements(By.cssSelector("main.kevin-show")).isEmpty(), "admin ji vidí");
        logout();
        driver.get(BASE_URL + "/kevin-ukazka.jsp");
        waitReady();
        assertTrue(driver.findElements(By.cssSelector("main.kevin-show")).isEmpty(), "návštěvník ne");
    }

    @Test
    @DisplayName("Every comment is listed on /admin/comments and can be deleted there")
    void deleteComment() throws Exception {
        int authorId = insertUser("ac" + uniq(), "USER");
        String text = "Admin IT comment " + uniq();
        update("INSERT INTO comments (lyric_id, user_id, content) VALUES (1, ?, ?)", authorId, text);
        int commentId = queryInt("SELECT id FROM comments WHERE user_id=? AND content=?", authorId, text);

        driver.get(BASE_URL + "/admin/comments");
        WebElement row = driver.findElement(By.xpath("//div[@id='commentList']//div[contains(@class,'report-row')][.//div[contains(@class,'report-text')][normalize-space()='" + text + "']]"));
        assertEquals("lyric", row.getAttribute("data-kind"));
        clickAndWaitReload(row.findElement(By.cssSelector("button.btn-delete")), true);

        assertTrue(driver.getCurrentUrl().endsWith("/admin/comments"), "got: " + driver.getCurrentUrl());
        assertFalse(exists("SELECT 1 FROM comments WHERE id=?", commentId), "comment should be deleted");
        assertFalse(bodyText().contains(text), "the deleted comment is gone from the list");
    }

    @Test
    @DisplayName("Newsletter admin lists a subscriber (address masked, not even in the page source) and can remove them")
    void removeNewsletterSubscriber() throws Exception {
        String email = "nl" + uniq() + "@example.com";
        update("INSERT INTO newsletter_emails (email, unsubscribe_token) VALUES (?, ?)", email, "tok" + uniq());
        String id = queryString("SELECT id FROM newsletter_emails WHERE email=?", email);
        try {
            driver.get(BASE_URL + "/admin/newsletter");
            assertTrue(bodyText().contains("nl•••@e•••.com"), "subscriber should be listed, masked");
            assertFalse(driver.getPageSource().contains(email), "the whole address is nowhere in the page");

            WebElement btn = driver.findElement(By.xpath(
                    "//form[@action='/admin/newsletter'][.//input[@name='id'][@value='" + id + "']]//button"));
            clickAndWaitReload(btn, true);

            assertFalse(exists("SELECT 1 FROM newsletter_emails WHERE email=?", email), "subscriber should be removed");
        } finally {
            update("DELETE FROM newsletter_emails WHERE email=?", email);
        }
    }

    @Test
    @DisplayName("Video form renames a video and links it to a song")
    void editVideo() throws Exception {
        String youtubeId = "it" + uniq();
        String songName = "IT Song " + uniq();
        update("INSERT INTO videos (youtube_id, title) VALUES (?, 'old title')", youtubeId);
        try {
            driver.get(BASE_URL + "/admin/track");
            ((org.openqa.selenium.JavascriptExecutor) driver).executeScript("document.querySelector('.admin-manual').open = true");   // ruční formulář je sbalený dole na stránce Přidat píseň
            driver.findElement(By.cssSelector("form[action='/admin/video'] input[name=youtube_id]")).sendKeys(youtubeId);
            driver.findElement(By.cssSelector("form[action='/admin/video'] input[name=title]")).sendKeys("New IT title");
            driver.findElement(By.cssSelector("form[action='/admin/video'] input[name=song_name]")).sendKeys(songName);
            driver.findElement(By.cssSelector("form[action='/admin/video'] input[name=year]")).sendKeys("2026");
            clickAndWaitReload(driver.findElement(By.cssSelector("form[action='/admin/video'] button[type=submit]")), false);

            assertEquals("New IT title", queryString("SELECT title FROM videos WHERE youtube_id=?", youtubeId));
            assertEquals(songName, queryString(
                    "SELECT s.name FROM videos v JOIN songs s ON s.id = v.song_id WHERE v.youtube_id=?", youtubeId));
        } finally {
            update("DELETE FROM videos WHERE youtube_id=?", youtubeId);
            update("DELETE FROM songs WHERE name=?", songName);
        }
    }

    @Test
    @DisplayName("A video from another channel (pasted as a link) and a song without video appear in the discography")
    void addOutsideSongsToDiscography() throws Exception {
        String youtubeId = "it" + uniq();
        String withVideo = "IT Feat " + uniq();
        String noVideo = "IT Spotify only " + uniq();
        try {
            driver.get(BASE_URL + "/admin/track");
            ((org.openqa.selenium.JavascriptExecutor) driver).executeScript("document.querySelector('.admin-manual').open = true");   // ruční formulář je sbalený dole na stránce Přidat píseň
            driver.findElement(By.cssSelector("form[action='/admin/video'] input[name=youtube_id]"))
                    .sendKeys("https://youtu.be/" + youtubeId + "?si=x");
            driver.findElement(By.cssSelector("form[action='/admin/video'] input[name=title]")).sendKeys("Other channel clip");
            driver.findElement(By.cssSelector("form[action='/admin/video'] input[name=song_name]")).sendKeys(withVideo);
            driver.findElement(By.cssSelector("form[action='/admin/video'] input[name=year]")).sendKeys("2024");
            clickAndWaitReload(driver.findElement(By.cssSelector("form[action='/admin/video'] button[type=submit]")), false);

            assertEquals(withVideo, queryString(
                    "SELECT s.name FROM videos v JOIN songs s ON s.id = v.song_id WHERE v.youtube_id=?", youtubeId));

            driver.findElement(By.cssSelector("form[action='/admin/video'] input[name=song_name]")).sendKeys(noVideo);
            clickAndWaitReload(driver.findElement(By.cssSelector("form[action='/admin/video'] button[type=submit]")), false);
            assertTrue(exists("SELECT 1 FROM songs WHERE name=?", noVideo));

            driver.get(BASE_URL + "/music.jsp");
            String disco = driver.findElement(By.cssSelector(".discography")).getText();
            assertTrue(disco.contains(withVideo), "song with outside video listed");
            assertTrue(disco.contains(noVideo), "song without video listed");
        } finally {
            update("DELETE FROM videos WHERE youtube_id=?", youtubeId);
            update("DELETE FROM songs WHERE name IN (?, ?)", withVideo, noVideo);
        }
    }

    @Test
    @DisplayName("Úprava písně: šest záložek, vždy vidět jen jedna; odkaz na jazyk textu otevře ten jazyk; nahoře co chybí")
    void songTabs() throws Exception {
        String name = "IT Tabs " + uniq();
        update("INSERT INTO songs (name, uuid) VALUES (?, UUID())", name);
        int songId = queryInt("SELECT id FROM songs WHERE name=?", name);
        try {
            driver.get(BASE_URL + "/admin/song?id=" + songId);
            assertEquals(6, driver.findElements(By.cssSelector(".song-tabs [data-tab]")).size());
            for (String tab : new String[]{"texty", "obrazky", "videa", "karaoke", "premiere", "zaklad"}) {
                jsClick(driver.findElement(By.cssSelector(".song-tabs [data-tab=" + tab + "]")));
                java.util.List<WebElement> open = driver.findElements(By.cssSelector(".song-tab-panel:not([hidden])"));
                assertEquals(1, open.size(), tab);
                assertEquals(tab, open.get(0).getAttribute("id"));
                assertTrue(open.get(0).isDisplayed(), tab);
            }
            String top = driver.findElement(By.cssSelector(".song-top")).getText();
            assertTrue(top.contains("chybí YouTube") && top.contains("bez textu"), top);
            // rozepsaný název a uložení jiného formuláře: zeptá se, a po „Zrušit“ zůstane všechno na místě
            JavascriptExecutor js = (JavascriptExecutor) driver;
            js.executeScript("window.dotazy = 0; window.confirm = function () { window.dotazy++; return false; };"
                    + "var n = document.querySelector('#zaklad input[name=name]'); n.value = 'rozepsané'; n.dispatchEvent(new Event('input', {bubbles: true}));"
                    + "document.querySelector('.locale-panel[data-panel=cs] textarea[name=words]').form.requestSubmit();");
            assertEquals(1L, js.executeScript("return window.dotazy;"));
            assertEquals("rozepsané", driver.findElement(By.cssSelector("#zaklad input[name=name]")).getAttribute("value"));
            assertFalse(((Boolean) js.executeScript("return getComputedStyle(document.querySelector('.site-footer')).display !== 'none';")), "admin je bez veřejné patičky");
            js.executeScript("document.querySelector('#zaklad form').reset(); window.confirm = function () { return true; };");
            driver.navigate().refresh();
            try { driver.switchTo().alert().accept(); } catch (org.openqa.selenium.NoAlertPresentException e) { /* prohlížeč se nezeptal */ }
            driver.get(BASE_URL + "/admin/lyrics?song=" + songId + "&lang=en");
            assertTrue(driver.findElement(By.cssSelector(".locale-panel[data-panel=en]")).isDisplayed(), "otevře se angličtina");
            assertFalse(driver.findElement(By.cssSelector(".locale-panel[data-panel=cs]")).isDisplayed());
        } finally {
            update("DELETE FROM songs WHERE id=?", songId);
        }
    }

    @Test
    @DisplayName("Deleting for real: a clip of a song, then its text, then the song – a song with text can't go by mistake")
    void deleteClipTextAndSong() throws Exception {
        String name = "IT Delete " + uniq(), youtubeId = ("it" + uniq() + "xxxxxxxxxxx").substring(0, 11);   // a real YouTube id is 11 characters
        update("INSERT INTO songs (name, uuid) VALUES (?, UUID())", name);
        int songId = queryInt("SELECT id FROM songs WHERE name=?", name);
        String uuid = queryString("SELECT uuid FROM songs WHERE id=?", songId);
        update("INSERT INTO videos (youtube_id, title, song_id) VALUES (?, 'IT clip', ?)", youtubeId, songId);
        update("INSERT INTO lyrics (song_id, lang, words) VALUES (?, 'cs', 'Řádek')", songId);
        JavascriptExecutor js = (JavascriptExecutor) driver;
        try {
            // the clip: from the database and onto the list the YouTube sync skips
            driver.get(BASE_URL + "/admin/song?uuid=" + uuid);
            js.executeScript("window.confirm = function () { return true; }");
            clickAndWaitReload(driver.findElement(By.xpath("//form[.//input[@name='action'][@value='delete_video']]//button")), false);
            assertFalse(exists("SELECT 1 FROM videos WHERE youtube_id=?", youtubeId), "the clip is gone from the database");
            assertTrue(exists("SELECT 1 FROM video_blocklist WHERE youtube_id=?", youtubeId));

            // the song still has its text: no delete button, only the way to the lyrics editor
            assertTrue(driver.findElements(By.xpath("//form[.//input[@name='action'][@value='delete_song']]")).isEmpty());

            // the text, on its own
            driver.get(BASE_URL + "/admin/lyrics?song=" + songId + "&lang=cs");
            js.executeScript("window.confirm = function () { return true; }");
            clickAndWaitReload(driver.findElement(By.cssSelector(".lyrics-delete button")), false);
            assertFalse(exists("SELECT 1 FROM lyrics WHERE song_id=?", songId), "the text is gone from the database");
            assertTrue(exists("SELECT 1 FROM songs WHERE id=?", songId), "the song stays");

            // now the song
            driver.get(BASE_URL + "/admin/song?uuid=" + uuid);
            jsClick(driver.findElement(By.cssSelector(".admin-danger input[name=confirm]")));
            clickAndWaitReload(driver.findElement(By.cssSelector(".admin-danger button[type=submit]")), false);
            assertFalse(exists("SELECT 1 FROM songs WHERE id=?", songId), "the song is gone from the database");
        } finally {
            update("DELETE FROM videos WHERE youtube_id=?", youtubeId);
            update("DELETE FROM video_blocklist WHERE youtube_id=?", youtubeId);
            update("DELETE FROM lyrics WHERE song_id=?", songId);
            update("DELETE FROM songs WHERE id=?", songId);
        }
    }

    @Test
    @DisplayName("Koš: smazaný klip i text (s komentáři) jdou vrátit, a záznam změn ví, kdo co smazal")
    void trashRestoresAndLogRemembers() throws Exception {
        String name = "IT Trash " + uniq(), youtubeId = ("it" + uniq() + "xxxxxxxxxxx").substring(0, 11);
        update("INSERT INTO songs (name, uuid) VALUES (?, UUID())", name);
        int songId = queryInt("SELECT id FROM songs WHERE name=?", name);
        String uuid = queryString("SELECT uuid FROM songs WHERE id=?", songId);
        int adminId = queryInt("SELECT id FROM users WHERE username=?", adminName);
        update("INSERT INTO videos (youtube_id, title, song_id) VALUES (?, 'IT trash clip', ?)", youtubeId, songId);
        update("INSERT INTO video_comments (youtube_id, user_id, content) VALUES (?, ?, 'Komentář u klipu')", youtubeId, adminId);
        update("INSERT INTO lyrics (song_id, lang, words) VALUES (?, 'cs', 'Řádek textu')", songId);
        int lyricId = queryInt("SELECT id FROM lyrics WHERE song_id=?", songId);
        update("INSERT INTO comments (lyric_id, user_id, content) VALUES (?, ?, 'Komentář u textu')", lyricId, adminId);
        JavascriptExecutor js = (JavascriptExecutor) driver;
        try {
            // smazat klip a text
            driver.get(BASE_URL + "/admin/song?uuid=" + uuid);
            js.executeScript("window.confirm = function () { return true; }");
            clickAndWaitReload(driver.findElement(By.xpath("//form[.//input[@name='action'][@value='delete_video']]//button")), false);
            driver.get(BASE_URL + "/admin/lyrics?song=" + songId + "&lang=cs");
            js.executeScript("window.confirm = function () { return true; }");
            clickAndWaitReload(driver.findElement(By.cssSelector(".lyrics-delete button")), false);
            assertFalse(exists("SELECT 1 FROM videos WHERE youtube_id=?", youtubeId));
            assertFalse(exists("SELECT 1 FROM comments WHERE lyric_id=?", lyricId));

            // v záznamu změn: kdo a co
            driver.get(BASE_URL + "/admin/history");
            String log = driver.findElement(By.id("log")).getText();
            assertTrue(log.contains("Smazání videa") && log.contains("Smazání textu") && log.contains(adminName), log);

            // vrátit obojí z koše
            for (String label : new String[]{"Video: IT trash clip", "Text (CS): " + name}) {
                WebElement btn = driver.findElement(By.xpath("//li[contains(@class,'trash-item')][.//span[contains(.,'" + label + "')]]//button"));
                clickAndWaitReload(btn, false);
            }
            assertTrue(exists("SELECT 1 FROM videos WHERE youtube_id=? AND song_id=?", youtubeId, songId), "klip je zpátky u písně");
            assertTrue(exists("SELECT 1 FROM video_comments WHERE youtube_id=?", youtubeId), "i s komentářem");
            assertFalse(exists("SELECT 1 FROM video_blocklist WHERE youtube_id=?", youtubeId), "a už není blokovaný");
            assertTrue(exists("SELECT 1 FROM lyrics WHERE id=? AND words='Řádek textu'", lyricId), "text je zpátky");
            assertTrue(exists("SELECT 1 FROM comments WHERE lyric_id=?", lyricId), "i s komentářem");
            assertTrue(driver.findElement(By.id("log")).getText().contains("Obnovení z koše"));
        } finally {
            update("DELETE FROM video_comments WHERE youtube_id=?", youtubeId);
            update("DELETE FROM videos WHERE youtube_id=?", youtubeId);
            update("DELETE FROM video_blocklist WHERE youtube_id=?", youtubeId);
            update("DELETE FROM lyrics WHERE song_id=?", songId);
            update("DELETE FROM songs WHERE id=?", songId);
            update("DELETE FROM admin_trash WHERE label LIKE ? OR label LIKE ?", "%IT trash clip%", "%" + name + "%");
        }
    }

    @Test
    @DisplayName("A clip that isn't a finished song is hidden from the site and stays on the blocklist for the YouTube sync")
    void hideUnfinishedClip() throws Exception {
        String youtubeId = "it" + uniq();
        update("INSERT INTO videos (youtube_id, title) VALUES (?, 'Skeli - IT Unfinished')", youtubeId);
        try {
            driver.get(BASE_URL + "/admin/lyrics");
            WebElement hide = driver.findElement(By.xpath(
                    "//form[contains(@class,'ls-video-hide')][.//input[@name='youtube_id'][@value='" + youtubeId + "']]//button"));
            ((JavascriptExecutor) driver).executeScript("window.confirm = function () { return true; }");
            clickAndWaitReload(hide, false);
            assertFalse(exists("SELECT 1 FROM videos WHERE youtube_id=?", youtubeId), "the clip is off the site");
            assertTrue(exists("SELECT 1 FROM video_blocklist WHERE youtube_id=?", youtubeId), "and on the list the sync skips");
            assertFalse(driver.findElements(By.cssSelector(".admin-flash")).isEmpty());
        } finally {
            update("DELETE FROM videos WHERE youtube_id=?", youtubeId);
            update("DELETE FROM video_blocklist WHERE youtube_id=?", youtubeId);
        }
    }

    @Test
    @DisplayName("Co čeká: a tick takes a clip without a song off the list (the clip stays on the site)")
    void tickOffTodo() throws Exception {
        String youtubeId = "it" + uniq();
        update("INSERT INTO videos (youtube_id, title, published_at) VALUES (?, 'Skeli - IT Feat Elsewhere', NOW())", youtubeId);
        try {
            driver.get(BASE_URL + "/admin.jsp");
            By tick = By.xpath("//section[@id='todo']//form[.//input[@name='id'][@value='" + youtubeId + "']]//button");
            assertFalse(driver.findElements(tick).isEmpty(), "the clip is on the to-do list with a tick");
            clickAndWaitReload(driver.findElement(tick), false);
            assertTrue(driver.findElements(tick).isEmpty(), "gone from the list");
            assertTrue(exists("SELECT 1 FROM videos WHERE youtube_id=? AND no_song_ok_at IS NOT NULL", youtubeId), "kept, marked fine");
        } finally {
            update("DELETE FROM videos WHERE youtube_id=?", youtubeId);
        }
    }

    @Test
    @DisplayName("Lyrics editor: new song, text saved and shown, clip turned into a song")
    void lyricsEditor() throws Exception {
        String songName = "IT Lyrics " + uniq();
        String youtubeId = "it" + uniq();
        update("INSERT INTO videos (youtube_id, title) VALUES (?, 'Skeli - IT Clip OFFICIAL VIDEO')", youtubeId);
        try {
            driver.get(BASE_URL + "/admin/track");
            driver.findElement(By.cssSelector(".ls-new input[name=name]")).sendKeys(songName);
            driver.findElement(By.cssSelector(".ls-new input[name=year]")).sendKeys("2026");
            clickAndWaitReload(driver.findElement(By.cssSelector(".ls-new button")), false);
            int songId = queryInt("SELECT id FROM songs WHERE name=?", songName);
            // nová píseň se otevře rovnou u sebe v záložce Texty
            assertTrue(driver.getCurrentUrl().contains("/admin/song?uuid=" + queryString("SELECT uuid FROM songs WHERE id=?", songId)), driver.getCurrentUrl());

            String text = "PrvnĂ­ Ĺ™Ăˇdek\nDruhĂ˝ Ĺ™Ăˇdek\n\nRefrĂ©n";
            WebElement ta = driver.findElement(By.cssSelector(".locale-panel[data-panel=cs] textarea[name=words]"));
            ta.sendKeys(text);
            clickAndWaitReload(driver.findElement(By.cssSelector(".locale-panel[data-panel=cs] form button[type=submit]")), false);
            assertEquals(text, queryString("SELECT words FROM lyrics WHERE song_id=? AND lang='cs'", songId));

            int lyricId = queryInt("SELECT id FROM lyrics WHERE song_id=? AND lang='cs'", songId);
            driver.get(BASE_URL + "/lyrics/" + lyricId);
            assertTrue(driver.findElement(By.cssSelector(".lyrics-text")).getText().contains("DruhĂ˝ Ĺ™Ăˇdek"));

            driver.get(BASE_URL + "/admin/lyrics");
            WebElement clip = driver.findElement(By.xpath(
                    "//form[contains(concat(' ', @class, ' '), ' ls-video ')][.//input[@name='youtube_id'][@value='" + youtubeId + "']]//button"));
            clickAndWaitReload(clip, false);
            assertEquals("IT Clip", queryString(
                    "SELECT s.name FROM videos v JOIN songs s ON s.id=v.song_id WHERE v.youtube_id=?", youtubeId));
        } finally {
            update("DELETE FROM lyrics WHERE song_id IN (SELECT id FROM songs WHERE name IN (?, 'IT Clip'))", songName);
            update("DELETE FROM videos WHERE youtube_id=?", youtubeId);
            update("DELETE FROM songs WHERE name IN (?, 'IT Clip')", songName);
        }
    }

    @Test
    @DisplayName("Píseň: obrázek v Diskografii jde vybrat ze snímků klipu a na Hudbě je pak vidět")
    void discoImagePicked() throws Exception {
        String songName = "IT Disco " + uniq(), yt = ("itd" + uniq()).substring(0, 11);
        update("INSERT INTO songs (uuid, name, year) VALUES (UUID(), ?, 2026)", songName);
        int songId = queryInt("SELECT id FROM songs WHERE name=?", songName);
        update("INSERT INTO videos (youtube_id, song_id, title, published_at) VALUES (?, ?, ?, NOW())", yt, songId, songName);
        try {
            driver.get(BASE_URL + "/admin/song?id=" + songId + "#disco-art");
            String src = "/yt-thumb/" + yt + "/maxres2.jpg";
            WebElement radio = driver.findElement(By.cssSelector("#disco-art input[name=src][value='" + src + "']"));
            jsClick(radio);
            clickAndWaitReload(driver.findElement(By.cssSelector("#disco-art .disco-src button[type=submit]")), false);
            assertEquals(src, queryString("SELECT disco_image FROM songs WHERE id=?", songId));
            driver.get(BASE_URL + "/music.jsp");
            assertTrue(driver.findElements(By.cssSelector(".discography img.disco-picked[src='" + src + "']")).size() > 0, "Diskografie bere vybraný snímek");
            // přehled Obrázky písní ukazuje u písně stejný hlavní obrázek se štítkem „vybraný“
            driver.get(BASE_URL + "/admin/disco");
            assertTrue(driver.findElements(By.cssSelector(".imgs-song .c-disco img[src='" + src + "']")).size() > 0, "přehled Obrázky písní ukazuje hlavní obrázek");
            // zpátky na automatický
            driver.get(BASE_URL + "/admin/song?id=" + songId + "#disco-art");
            jsClick(driver.findElement(By.cssSelector("#disco-art input[name=src][value='']")));
            clickAndWaitReload(driver.findElement(By.cssSelector("#disco-art .disco-src button[type=submit]")), false);
            assertNull(queryString("SELECT disco_image FROM songs WHERE id=?", songId));
        } finally {
            update("DELETE FROM videos WHERE youtube_id=?", yt);
            update("DELETE FROM songs WHERE id=?", songId);
        }
    }

    @Test
    @DisplayName("Píseň: přepínač Spolupráce ji přesune v Diskografii pod moje skladby; uložení názvu nesmaže Spotify a Apple ID")
    void collabToggle() throws Exception {
        String songName = "IT Collab " + uniq(), yt = ("itc" + uniq()).substring(0, 11);
        update("INSERT INTO songs (uuid, name, year, spotify_id, apple_music_id) VALUES (UUID(), ?, 2099, '4iV5W9uYEdYUVa79Axb7Rh', '1234567890')", songName);
        int songId = queryInt("SELECT id FROM songs WHERE name=?", songName);
        update("INSERT INTO videos (youtube_id, song_id, title, published_at) VALUES (?, ?, ?, NOW())", yt, songId, songName);
        try {
            driver.get(BASE_URL + "/admin/song?id=" + songId);
            WebElement box = driver.findElement(By.cssSelector("#zaklad input[name=collab]"));
            assertFalse(box.isSelected(), "nová píseň není spolupráce");
            jsClick(box);
            clickAndWaitReload(box.findElement(By.xpath("ancestor::form//button[@type='submit']")), false);
            assertEquals(1, queryInt("SELECT collab FROM songs WHERE id=?", songId));
            // formulář „Píseň“ neposílá Spotify ani Apple Music – dřív je tím smazal
            assertEquals("4iV5W9uYEdYUVa79Axb7Rh", queryString("SELECT spotify_id FROM songs WHERE id=?", songId));
            assertEquals("1234567890", queryString("SELECT apple_music_id FROM songs WHERE id=?", songId));
            driver.get(BASE_URL + "/music.jsp");
            assertTrue(driver.findElement(By.cssSelector(".discography .collab-grid")).getAttribute("innerHTML").contains(songName),
                    "spolupráce je v Diskografii až v části Spolupráce");
            // zpátky mezi moje skladby
            driver.get(BASE_URL + "/admin/song?id=" + songId);
            box = driver.findElement(By.cssSelector("#zaklad input[name=collab]"));
            assertTrue(box.isSelected());
            jsClick(box);
            clickAndWaitReload(box.findElement(By.xpath("ancestor::form//button[@type='submit']")), false);
            assertEquals(0, queryInt("SELECT collab FROM songs WHERE id=?", songId));
        } finally {
            update("DELETE FROM videos WHERE youtube_id=?", yt);
            update("DELETE FROM songs WHERE id=?", songId);
        }
    }

    @Test
    @DisplayName("Song hub: the picture in the Texty row is dragged and resized by hand, then automatic again")
    void rowArtPlacedByHand() throws Exception {
        String songName = "IT Row Art " + uniq();
        update("INSERT INTO songs (uuid, name, year, preview_image_url) VALUES (UUID(), ?, 2026, '/img/IMG_0090.webp')", songName);
        int songId = queryInt("SELECT id FROM songs WHERE name=?", songName);
        update("INSERT INTO lyrics (song_id, lang, words, score) VALUES (?, 'cs', 'ĹĂˇdek', 0)", songId);
        try {
            driver.get(BASE_URL + "/admin/song?id=" + songId + "#obrazky");   // editory obrázků jsou v záložce Obrázky
            new org.openqa.selenium.support.ui.WebDriverWait(driver, java.time.Duration.ofSeconds(10)).until(d ->
                    (Boolean) ((org.openqa.selenium.JavascriptExecutor) d).executeScript(
                            "var i = document.querySelector('.art-desk img'); return i.complete && i.naturalWidth > 0;"));
            jsClick(driver.findElement(By.cssSelector("button[data-place=texty]")));   // editor řádku v Textech se otevírá tlačítkem
            WebElement row = driver.findElement(By.cssSelector(".art-desk .art-row"));
            ((org.openqa.selenium.JavascriptExecutor) driver).executeScript("arguments[0].scrollIntoView({block:'center'})", row);
            ((org.openqa.selenium.JavascriptExecutor) driver).executeScript(
                    "var r = document.getElementById('artZoom'); r.value = 150; r.dispatchEvent(new Event('input'));");
            new org.openqa.selenium.interactions.Actions(driver).dragAndDropBy(row, 0, 30).perform();
            new org.openqa.selenium.interactions.Actions(driver).dragAndDropBy(row, 300, 0).perform();
            assertTrue(Double.parseDouble(driver.findElement(By.id("artX")).getAttribute("value")) > 5, "the picture moves sideways too");
            String dir = System.getProperty("it.shots");
            if (dir != null) ((org.openqa.selenium.JavascriptExecutor) driver).executeScript(
                    "document.querySelectorAll('[class*=cookie]').forEach(function (e) { e.remove(); });");
            if (dir != null) java.nio.file.Files.write(java.nio.file.Path.of(dir, "row-art-admin.png"),
                    driver.findElement(By.id("row-art")).getScreenshotAs(org.openqa.selenium.OutputType.BYTES));
            clickAndWaitReload(driver.findElement(By.cssSelector("#artForm button[type=submit]:not([name])")), false);

            assertEquals(1.5, Double.parseDouble(queryString("SELECT art_zoom FROM songs WHERE id=?", songId)), 0.001);
            double y = Double.parseDouble(queryString("SELECT art_y FROM songs WHERE id=?", songId));
            assertTrue(y < 45, "dragging down shows a higher part of the picture on the middle line, got " + y);
            assertTrue(Double.parseDouble(queryString("SELECT art_x FROM songs WHERE id=?", songId)) > 5, "moved to the right");

            driver.get(BASE_URL + "/texty.jsp?lang=cs");   // testovací píseň má jen český text
            String style = driver.findElement(By.cssSelector(".song-row[data-song='" + songId + "'] img")).getAttribute("style");
            assertTrue(style.contains("--az: 1.5"), "got: " + style);

            driver.get(BASE_URL + "/admin/song?id=" + songId + "#obrazky");   // editory obrázků jsou v záložce Obrázky
            clickAndWaitReload(driver.findElement(By.cssSelector("#artForm button[name=auto]")), false);
            assertNull(queryString("SELECT art_zoom FROM songs WHERE id=?", songId));
            if (dir != null) {
                jsClick(driver.findElement(By.id("artWhole")));
                java.nio.file.Files.write(java.nio.file.Path.of(dir, "row-art-whole.png"),
                        driver.findElement(By.id("row-art")).getScreenshotAs(org.openqa.selenium.OutputType.BYTES));
            }
            driver.get(BASE_URL + "/texty.jsp?lang=cs");   // testovací píseň má jen český text
            assertNull(driver.findElement(By.cssSelector(".song-row[data-song='" + songId + "'] img")).getAttribute("data-manual"));
        } finally {
            update("DELETE FROM lyrics WHERE song_id=?", songId);
            update("DELETE FROM songs WHERE id=?", songId);
        }
    }

    @Test
    @DisplayName("Nástěnka ukáže čtyři čísla a jeden graf, Statistiky 10 widgetů za celou dobu a počítadla jdou vynulovat")
    void visitStatsAndReset() throws Exception {
        driver.get(BASE_URL + "/admin.jsp");
        assertEquals(4, driver.findElements(By.cssSelector(".nd-nums .nd-num")).size(), "čtyři čísla");
        assertEquals(1, driver.findElements(By.cssSelector(".nd-people svg[data-tips]")).size(), "jeden graf lidí po dnech");
        driver.get(BASE_URL + "/admin.jsp?days=1");
        assertEquals(24, driver.findElements(By.cssSelector(".nd-people .hour")).size(), "dnes = příchody po hodinách");
        assertEquals(0, driver.findElements(By.cssSelector(".nd-people svg[data-tips]")).size(), "dnes bez křivky");
        driver.get(BASE_URL + "/admin/stats?d=0");
        assertEquals(11, driver.findElements(By.cssSelector("[data-widgets] > .w")).size(), "widgety statistik (i CatSmash)");
        assertFalse(driver.findElements(By.cssSelector("details#stats")).isEmpty(), "jak se počítá a vynulování dole");
        assertNotNull(driver.findElement(By.cssSelector(".st-editbar")).getAttribute("hidden"), "panel úprav je po načtení schovaný");

        WebElement form = driver.findElement(By.cssSelector("form[action='/admin/stats-reset']"));
        jsClick(form.findElement(By.name("confirm")));
        clickAndWaitReload(form.findElement(By.cssSelector("button[type=submit]")), false);
        assertTrue(driver.getCurrentUrl().contains("statsReset=1"), "got: " + driver.getCurrentUrl());
        assertEquals(0, queryInt("SELECT COUNT(*) FROM lyric_views"));
        assertEquals(0, queryInt("SELECT COUNT(*) FROM visit_days"));
    }

    private WebElement userRow(String username) {
        return driver.findElement(By.xpath("//table[contains(@class,'admin-table')]//tr[td[normalize-space()='"
                + username + "']]"));
    }

    @Test
    @DisplayName("Add a track from YouTube: link, check, one button - the song, its clip, Spotify and lyrics are in")
    void addTrackInOneGo() throws Exception {
        String youtubeId = "it" + uniq();
        String songName = "IT Track " + uniq();
        try {
            driver.get(BASE_URL + "/admin/track");
            driver.findElement(By.cssSelector(".track-lookup input[name=url]")).sendKeys("https://youtu.be/" + youtubeId);
            clickAndWaitReload(driver.findElement(By.cssSelector(".track-lookup button[type=submit]")), false);
            WebElement form = driver.findElement(By.cssSelector("form.track-form"));
            assertEquals(youtubeId, form.findElement(By.name("youtube_id")).getAttribute("value"), "the ID is read from the link");
            jsClick(form.findElement(By.cssSelector("input[name=song_mode][value=new]")));
            WebElement name = form.findElement(By.name("song_name"));
            name.clear();
            name.sendKeys(songName);
            form.findElement(By.name("year")).clear();
            form.findElement(By.name("year")).sendKeys("2026");
            form.findElement(By.name("spotify")).sendKeys("https://open.spotify.com/track/0123456789abcdefABCDEF?si=x");
            form.findElement(By.name("lyrics")).sendKeys("první řádek\ndruhý řádek");
            clickAndWaitReload(form.findElement(By.cssSelector("button[type=submit]")), false);

            assertTrue(driver.getCurrentUrl().contains("/admin/song?uuid="), "the new song opens, got " + driver.getCurrentUrl());
            assertEquals(songName, queryString("SELECT s.name FROM videos v JOIN songs s ON s.id = v.song_id WHERE v.youtube_id=?", youtubeId));
            assertEquals("0123456789abcdefABCDEF", queryString("SELECT spotify_id FROM songs WHERE name=?", songName));
            assertTrue(queryString("SELECT l.words FROM lyrics l JOIN songs s ON s.id = l.song_id WHERE s.name=? AND l.lang='cs'", songName).startsWith("první řádek"));
        } finally {
            update("DELETE l FROM lyrics l JOIN songs s ON s.id = l.song_id WHERE s.name=?", songName);
            update("DELETE FROM videos WHERE youtube_id=?", youtubeId);
            update("DELETE FROM songs WHERE name=?", songName);
        }
    }

    @Test
    @DisplayName("Quotes for the home page can be added, edited and deleted")
    void quotesCanBeManaged() throws Exception {
        String line = "IT citát " + uniq();
        try {
            driver.get(BASE_URL + "/admin/quotes?new=1");
            WebElement add = driver.findElement(By.cssSelector("form.quote-form input[name=action][value=add]")).findElement(By.xpath("./ancestor::form"));
            new Select(add.findElement(By.name("song_id"))).selectByIndex(1);
            add.findElement(By.name("line1")).sendKeys("„" + line);
            add.findElement(By.name("line2")).sendKeys("druhý řádek“");
            clickAndWaitReload(add.findElement(By.cssSelector("button[type=submit]")), false);
            assertEquals(line, queryString("SELECT line1 FROM home_quotes WHERE line1=?", line), "saved without the quotation marks");
            int id = queryInt("SELECT id FROM home_quotes WHERE line1=?", line);

            driver.get(BASE_URL + "/admin/quotes?edit=" + id);
            WebElement card = driver.findElement(By.cssSelector(".am-form"));
            WebElement l2 = card.findElement(By.name("line2"));
            l2.clear();
            l2.sendKeys("upravený řádek");
            clickAndWaitReload(card.findElement(By.cssSelector("form.quote-form button[type=submit]")), false);
            assertEquals("upravený řádek", queryString("SELECT line2 FROM home_quotes WHERE id=?", id));

            card = driver.findElement(By.id("q" + id));
            WebElement del = card.findElement(By.cssSelector("form.quote-delete button"));
            ((org.openqa.selenium.JavascriptExecutor) driver).executeScript("window.confirm = () => true");
            clickAndWaitReload(del, false);
            assertFalse(exists("SELECT 1 FROM home_quotes WHERE id=?", id), "deleted");
        } finally {
            update("DELETE FROM home_quotes WHERE line1=?", line);
        }
    }

    private void setRole(String username, String role) {
        driver.get(BASE_URL + "/admin_users.jsp");
        WebElement row = userRow(username);
        new Select(row.findElement(By.name("role"))).selectByVisibleText(role);
        WebElement save = row.findElement(By.cssSelector("input[name=action][value=role]"))
                .findElement(By.xpath("./ancestor::form//button"));
        clickAndWaitReload(save, false);
    }
}
