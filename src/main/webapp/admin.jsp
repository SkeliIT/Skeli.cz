<%@ include file="includes/header.jsp" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%
  // the dashboard numbers (dao/AdminDao); the page still works when they can't be read
  java.util.Map<String, Integer> st = new java.util.HashMap<>();
  try {
    st = new com.github.skeliit.dao.AdminDao().stats();
  } catch (java.sql.SQLException e) {
    application.log("Admin stats", e);
  }
  String adminName = com.github.skeliit.WebUtils.escapeHtml(session.getAttribute("username"));
  int nReports = st.getOrDefault("reports", 0), nClipsAlone = st.getOrDefault("clipsWithoutSong", 0), nNoText = st.getOrDefault("songsWithoutLyrics", 0), nSiteReports = st.getOrDefault("siteReports", 0), nLyricHelp = st.getOrDefault("lyricHelp", 0);
  // which ones, so the to-do list says what it means (a clip on YouTube that isn't joined to a song of the catalogue
  // doesn't show in the discography or among the lyrics)
  java.util.List<String[]> clipNames = new java.util.ArrayList<>(), noTextNames = new java.util.ArrayList<>();
  try {
    com.github.skeliit.dao.AdminDao todo = new com.github.skeliit.dao.AdminDao();
    if (nClipsAlone > 0) clipNames = todo.clipsWithoutSong();
    if (nNoText > 0) noTextNames = todo.songsWithoutLyrics();
  } catch (java.sql.SQLException e) {
    application.log("Admin to-do", e);
  }
  int nUserReports = 0;
  try { nUserReports = new com.github.skeliit.dao.ModerationDao().openReportCount(); } catch (java.sql.SQLException e) { application.log("Admin to-do", e); }
  int nChatReports = 0;
  try { nChatReports = new com.github.skeliit.dao.ChatDao().openReportCount(); } catch (java.sql.SQLException e) { application.log("Admin to-do", e); }
  // tvar slova podle čísla (1 komentář, 2 komentáře, 5 komentářů) – společné pravidlo I18n.plural
  java.util.function.BiFunction<String[], Long, String> word = (w, c) -> { String f = com.github.skeliit.I18n.plural("cs", c); return "one".equals(f) ? w[0] : "few".equals(f) ? w[1] : w[2]; };
  java.util.function.Function<Long, String> num = v -> com.github.skeliit.I18n.number("cs", v);
  // píseň, ke které patří ten nejnovější (na její stránce v adminu jsou texty)
  int lyricHelpSong = 0;
  if (nLyricHelp > 0) {
    try { java.util.List<com.github.skeliit.model.LyricHelp> lh = new com.github.skeliit.dao.LyricHelpDao().sent(0); if (!lh.isEmpty()) lyricHelpSong = lh.get(0).songId; }
    catch (java.sql.SQLException e) { application.log("Lyric help", e); }
  }

  // jedno období pro celou nástěnku: dnes, 7 nebo 30 dní (porovnává se s předchozím stejně dlouhým)
  String daysParam = request.getParameter("days");
  int dashDays = "1".equals(daysParam) ? 1 : "30".equals(daysParam) ? 30 : 7;
  String periodText = dashDays == 1 ? "dnes" : "za " + dashDays + " dní";
  java.util.Map<String, com.github.skeliit.service.DashboardStats.Tile> tile = new java.util.HashMap<>();
  com.github.skeliit.service.DashboardStats.Today td = null;
  java.util.List<String[]> topSongs = new java.util.ArrayList<>(), sources = new java.util.ArrayList<>();
  try {
    for (com.github.skeliit.service.DashboardStats.Tile k : com.github.skeliit.service.DashboardStats.tiles(dashDays)) tile.put(k.key, k);
    td = com.github.skeliit.service.DashboardStats.today();
    topSongs = com.github.skeliit.service.VisitStats.topPlaysAll(dashDays, 5);
    sources = com.github.skeliit.service.MarketingStats.visitsBy("source", dashDays);
  } catch (java.sql.SQLException e) { application.log("Dashboard", e); }
  long nPeople = tile.containsKey("people") ? tile.get("people").getTotal() : 0, nPlays = tile.containsKey("plays") ? tile.get("plays").getTotal() : 0;
  long nOut = 0;
  for (String k : new String[]{"spotify", "youtube", "apple"}) if (tile.containsKey(k)) { nOut += tile.get(k).getTotal(); }
  long nNewComments = tile.containsKey("comments") ? tile.get("comments").getTotal() : 0, nNewUsers = tile.containsKey("users") ? tile.get("users").getTotal() : 0;
  long sourcesTotal = 0; for (String[] r : sources) sourcesTotal += Long.parseLong(r[1]);
  int nTodo = 0; for (int v : new int[]{nChatReports, nUserReports, nReports, nSiteReports, nLyricHelp, nClipsAlone, nNoText}) if (v > 0) nTodo++;
%>
<%-- Nástěnka odpovídá na čtyři otázky: co mám vyřídit, kolik lidí chodí a roste to, co poslouchají (a jdou pak na Spotify),
     odkud přišli. Všechno ostatní patří do Statistik (/admin/stats). --%>
<main class="admin-page">
  <%@ include file="/includes/admin-nav.jspf" %>

  <header class="admin-head nd-head">
    <h2>Ahoj, <%= adminName %></h2>
    <a class="nd-btn main" href="/admin/track"><i class="fa-solid fa-plus" aria-hidden="true"></i> Přidat píseň</a>
    <a class="nd-btn" href="/admin/newsletter"><i class="fa-solid fa-envelope-open-text" aria-hidden="true"></i> Novinky e-mailem</a>
  </header>

  <%-- 1. CO ČEKÁ (stejný seznam čte Kevin) --%>
  <section class="admin-card nd-todo" id="todo">
    <h3><i class="fa-solid fa-list-check" aria-hidden="true"></i> Co čeká <% if (nTodo > 0) { %><span class="nd-count"><%= nTodo %></span><% } %></h3>
    <% if (nTodo == 0) { %>
      <p class="admin-done"><i class="fa-solid fa-circle-check" aria-hidden="true"></i> Všechno hotovo. Můžeš jít nahrávat.</p>
    <% } else { %>
    <ul class="nd-list">
      <% if (nChatReports > 0) { %><li class="urgent"><span class="nd-ic"><i class="fa-solid fa-comments" aria-hidden="true"></i></span><div class="nd-t"><b><%= nChatReports %>&nbsp;<%= word.apply(new String[]{"nahlášená zpráva", "nahlášené zprávy", "nahlášených zpráv"}, (long) nChatReports) %></b><small>Někdo nahlásil zprávu v chatu.</small></div><a class="nd-btn main" href="/admin_users.jsp#chat-reports">Rozhodnout</a></li><% } %>
      <% if (nUserReports > 0) { %><li class="urgent"><span class="nd-ic"><i class="fa-solid fa-flag" aria-hidden="true"></i></span><div class="nd-t"><b><%= nUserReports %>&nbsp;<%= word.apply(new String[]{"nahlášený profil", "nahlášené profily", "nahlášených profilů"}, (long) nUserReports) %></b><small>Někdo nahlásil profil uživatele.</small></div><a class="nd-btn main" href="/admin_users.jsp#reports">Rozhodnout</a></li><% } %>
      <% if (nReports > 0) { %><li class="urgent"><span class="nd-ic"><i class="fa-solid fa-flag" aria-hidden="true"></i></span><div class="nd-t"><b><%= nReports %>&nbsp;<%= word.apply(new String[]{"nahlášený komentář", "nahlášené komentáře", "nahlášených komentářů"}, (long) nReports) %></b><small>Někdo ho označil jako nevhodný.</small></div><a class="nd-btn main" href="/admin/comments#reports">Rozhodnout</a></li><% } %>
      <% if (nSiteReports > 0) { %><li class="urgent"><span class="nd-ic"><i class="fa-solid fa-triangle-exclamation" aria-hidden="true"></i></span><div class="nd-t"><b><%= nSiteReports %>&nbsp;<%= word.apply(new String[]{"nahlášený problém na webu", "nahlášené problémy na webu", "nahlášených problémů na webu"}, (long) nSiteReports) %></b><small>Poslali ho návštěvníci přes Kevina.</small></div><a class="nd-btn main" href="/admin/feedback#reports">Podívat se</a></li><% } %>
      <% if (nLyricHelp > 0) { %><li><span class="nd-ic"><i class="fa-solid fa-pen-nib" aria-hidden="true"></i></span><div class="nd-t"><b><%= nLyricHelp %>&nbsp;<%= word.apply(new String[]{"poslaný text k písni", "poslané texty k písním", "poslaných textů k písním"}, (long) nLyricHelp) %></b><small>Návštěvníci pomáhají s textem. Přečti, opiš do písně a smaž.</small></div><a class="nd-btn" href="/admin/song?id=<%= lyricHelpSong %>#lyric-help">Přečíst</a></li><% } %>
      <% if (nClipsAlone > 0) { %><li><span class="nd-ic"><i class="fa-solid fa-film" aria-hidden="true"></i></span><div class="nd-t"><b><%= nClipsAlone %>&nbsp;<%= word.apply(new String[]{"video bez písně", "videa bez písně", "videí bez písně"}, (long) nClipsAlone) %></b><small>Na YouTube je, ale na webu nepatří k žádné písni. Přiřaď ho, nebo odklikni ✓.</small><details class="nd-which"><summary>Ukázat které</summary><ul class="todo-items"><% for (String[] it : clipNames) { %><li><span><%= com.github.skeliit.WebUtils.escapeHtml(it[1]) %></span><form method="post" action="/admin/todo"><input type="hidden" name="csrf" value="${csrf}"><input type="hidden" name="kind" value="clip"><input type="hidden" name="id" value="<%= com.github.skeliit.WebUtils.escapeHtml(it[0]) %>"><button type="submit" class="todo-ok" title="Hotovo – takhle je to správně, už neukazovat" aria-label="Hotovo: <%= com.github.skeliit.WebUtils.escapeHtml(it[1]) %>"><i class="fa-solid fa-check" aria-hidden="true"></i></button></form></li><% } %></ul></details></div><a class="nd-btn" href="/admin/lyrics">Přiřadit</a></li><% } %>
      <% if (nNoText > 0) { %><li><span class="nd-ic"><i class="fa-solid fa-align-left" aria-hidden="true"></i></span><div class="nd-t"><b><%= nNoText %>&nbsp;<%= word.apply(new String[]{"píseň bez textu", "písně bez textu", "písní bez textu"}, (long) nNoText) %></b><small>Doplň text, nebo odklikni ✓, když má zůstat bez něj.</small><details class="nd-which"><summary>Ukázat které</summary><ul class="todo-items"><% for (String[] it : noTextNames) { %><li><span><%= com.github.skeliit.WebUtils.escapeHtml(it[1]) %></span><form method="post" action="/admin/todo"><input type="hidden" name="csrf" value="${csrf}"><input type="hidden" name="kind" value="song"><input type="hidden" name="id" value="<%= com.github.skeliit.WebUtils.escapeHtml(it[0]) %>"><button type="submit" class="todo-ok" title="Hotovo – takhle je to správně, už neukazovat" aria-label="Hotovo: <%= com.github.skeliit.WebUtils.escapeHtml(it[1]) %>"><i class="fa-solid fa-check" aria-hidden="true"></i></button></form></li><% } %></ul></details></div><a class="nd-btn" href="/admin/lyrics">Doplnit</a></li><% } %>
    </ul>
    <% } %>
  </section>

  <%-- 2. LIDÉ NA WEBU: čtyři čísla a jeden graf --%>
  <section class="admin-card nd-people">
    <div class="nd-bar">
      <h3><i class="fa-solid fa-users" aria-hidden="true"></i> Lidé na webu</h3>
      <nav class="play-tabs play-period" aria-label="Období pro celou nástěnku">
        <% for (String[] p : new String[][]{{"1", "Dnes"}, {"7", "7 dní"}, {"30", "30 dní"}}) { boolean on = p[0].equals(String.valueOf(dashDays)); %>
        <a href="/admin.jsp?days=<%= p[0] %>"<%= on ? " class=\"on\" aria-current=\"true\"" : "" %>><%= p[1] %></a>
        <% } %>
      </nav>
    </div>
    <div class="nd-nums">
      <div class="nd-num"><span><i class="nd-live" aria-hidden="true"></i>Právě teď</span><b><%= td == null ? "–" : num.apply((long) td.online) %></b></div>
      <div class="nd-num"><span>Lidí <%= periodText %></span><b><%= num.apply(nPeople) %></b>
        <% if (dashDays == 1) { if (td != null) { %><small><%= td.getVersusYesterday() %></small><% } } else if (tile.containsKey("people")) { %><small class="st-<%= tile.get("people").getTrend() %>"><%= tile.get("people").getTrendText() %></small><% } %></div>
      <div class="nd-num"><span>Přehrání <%= periodText %></span><b><%= num.apply(nPlays) %></b>
        <% if (dashDays == 1) { %><small>včera celkem <%= tile.containsKey("plays") ? num.apply(tile.get("plays").getPrevious()) : "–" %></small><% } else if (tile.containsKey("plays")) { %><small class="st-<%= tile.get("plays").getTrend() %>"><%= tile.get("plays").getTrendText() %></small><% } %></div>
      <div class="nd-num"><span>Šli poslouchat ven</span><b><%= num.apply(nOut) %></b>
        <small class="st-svc"><% for (String[] s : new String[][]{{"spotify", "Spotify"}, {"youtube", "YouTube"}, {"apple", "Apple"}}) { %><span style="--c:<%= com.github.skeliit.service.StatsCharts.brand(s[0]) %>"><i aria-hidden="true"></i><%= s[1] %> <strong><%= tile.containsKey(s[0]) ? num.apply(tile.get(s[0]).getTotal()) : "0" %></strong></span> <% } %></small></div>
    </div>
    <% if (dashDays == 1 && td != null) { %>
    <p class="nd-leg">Příchody po hodinách <span class="lg lg-today">dnes</span> <span class="lg lg-yest">včera</span></p>
    <div class="hours" role="img" aria-label="Příchody na web po hodinách, dnes a včera">
      <% for (int i = 0; i < 24; i++) { %>
      <div class="hour<%= i == td.hourNow ? " now" : i > td.hourNow ? " later" : "" %>" title="<%= i %>:00–<%= i %>:59&#10;Dnes: <%= i > td.hourNow ? "ještě nebylo" : String.valueOf(td.hours[i]) %>&#10;Včera: <%= td.hoursYesterday[i] %>">
        <span class="bar-y" style="--h:<%= td.pct(td.hoursYesterday[i]) %>%"></span><span class="bar-t" style="--h:<%= td.pct(td.hours[i]) %>%"></span>
        <% if (i % 6 == 0) { %><small><%= i %></small><% } %>
      </div>
      <% } %>
    </div>
    <% } else if (tile.containsKey("people")) { %>
    <p class="nd-leg">Lidé po dnech <span class="lg lg-today">teď</span> <span class="lg lg-prev">předtím</span></p>
    <%= com.github.skeliit.service.StatsCharts.peopleLine(tile.get("people").series, dashDays) %>
    <% } %>
  </section>

  <div class="nd-two">
    <%-- 3. CO POSLOUCHAJÍ --%>
    <section class="admin-card nd-songs">
      <h3><i class="fa-solid fa-music" aria-hidden="true"></i> Co poslouchají <small><%= periodText %></small></h3>
      <% if (topSongs.isEmpty()) { %><p class="st-note">Za tohle období zatím nic.</p><% } else { long max = Math.max(1, Long.parseLong(topSongs.get(0)[1])); %>
      <ol class="st-rank">
        <% int ri = 0; for (String[] r : topSongs) { long v = Long.parseLong(r[1]); ri++; %><li style="--w:<%= Math.round(v * 100.0 / max) %>%"><span class="st-rk"><%= ri %></span><span class="st-rn"><%= com.github.skeliit.WebUtils.escapeHtml(r[0]) %></span><b><%= num.apply(v) %>×</b></li><% } %>
      </ol>
      <p class="st-note">Texty, videa a karaoke dohromady.</p>
      <% } %>
    </section>

    <%-- 4. ODKUD PŘIŠLI --%>
    <section class="admin-card nd-from">
      <h3><i class="fa-solid fa-route" aria-hidden="true"></i> Odkud přišli <small><%= periodText %></small></h3>
      <% if (sources.isEmpty()) { %><p class="st-note">Za tohle období zatím nic.</p><% } else { long max = Math.max(1, Long.parseLong(sources.get(0)[1])); %>
      <ol class="st-bars">
        <% for (String[] r : sources.subList(0, Math.min(5, sources.size()))) { long v = Long.parseLong(r[1]); String[] lb = com.github.skeliit.service.StatsCharts.source(r[0]); %>
        <li style="--w:<%= Math.round(v * 100.0 / max) %>%;--c:<%= com.github.skeliit.service.StatsCharts.brand(r[0]) %>"><i class="<%= lb[1] %>" aria-hidden="true"></i><span><%= com.github.skeliit.WebUtils.escapeHtml(lb[0]) %></span><em aria-hidden="true"></em><b><%= num.apply(v) %></b><small><%= Math.round(v * 100.0 / Math.max(1, sourcesTotal)) %> %</small></li>
        <% } %>
      </ol>
      <% } %>
    </section>
  </div>

  <p class="nd-foot">
    <a href="/admin/comments"><i class="fa-solid fa-comments" aria-hidden="true"></i> Nové komentáře: <b><%= num.apply(nNewComments) %></b></a>
    <a href="/admin_users.jsp"><i class="fa-solid fa-user-plus" aria-hidden="true"></i> Nové účty: <b><%= num.apply(nNewUsers) %></b></a>
    <a href="/admin/stats?d=<%= dashDays %>">Všechny statistiky <i class="fa-solid fa-arrow-right" aria-hidden="true"></i></a>
  </p>
</main>

<%@ include file="includes/footer.jsp" %>
