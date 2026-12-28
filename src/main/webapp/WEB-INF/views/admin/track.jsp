<%@ include file="/includes/header.jsp" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib uri="http://java.sun.com/jsp/jstl/core" prefix="c" %>

<main class="admin-page admin-track-page">
  <%@ include file="/includes/admin-nav.jspf" %>
  <header class="am-head"><div><h2>Přidat píseň</h2><p>S videem z YouTube, nebo bez něj. Všechno jde později doplnit u písně.</p></div></header>
  <c:if test="${not empty error}"><p class="admin-flash error"><c:out value="${error}"/></p></c:if>
  <c:if test="${param.msg == 'bad_youtube'}"><p class="admin-flash error">Tohle nevypadá jako odkaz na YouTube video.</p></c:if>
  <c:if test="${param.msg == 'bad_name'}"><p class="admin-flash error">Nová píseň potřebuje název.</p></c:if>
  <c:if test="${param.msg == 'link_taken'}"><p class="admin-flash error">Ten odkaz na Spotify nebo Apple Music už patří jiné písni.</p></c:if>

  <% if ("saved".equals(request.getParameter("manual"))) { %><p class="admin-flash"><i class="fa-solid fa-circle-check" aria-hidden="true"></i> Uloženo.</p><% } %>

  <%-- krok 1: odkaz --%>
  <section class="admin-card am-form">
  <h3>S videem z YouTube</h3>
  <p class="am-note">Vlož odkaz. Název, rok a obrázek se načtou samy a ty je jen zkontroluješ.</p>
  <form method="get" action="/admin/track" class="admin-form track-lookup">
    <label>Odkaz na YouTube
      <input name="url" type="text" required placeholder="https://www.youtube.com/watch?v=…" value="<c:out value='${empty draft ? param.url : draft.youtubeId}'/>" autofocus>
    </label>
    <button type="submit" class="nd-btn main">Načíst</button>
  </form>
  </section>

  <%-- krok 2: kontrola a uložení --%>
  <c:if test="${not empty draft}">
    <form method="post" action="/admin/track" class="admin-card admin-form am-form track-form">
      <input type="hidden" name="csrf" value="${csrf}">
      <input type="hidden" name="youtube_id" value="<c:out value='${draft.youtubeId}'/>">
      <div class="track-preview">
        <img src="<c:out value='${draft.thumbUrl}'/>" alt="">
        <div>
          <label>Název videa (jak je na YouTube)
            <input name="video_title" value="<c:out value='${draft.videoTitle}'/>">
          </label>
          <c:if test="${not empty draft.linkedSongId}">
            <p class="text-dim">Tohle video už je u písně <a href="/admin/song?uuid=${draft.linkedSongUuid}"><c:out value="${draft.linkedSongName}"/></a>. Uložením ho můžeš přesunout jinam.</p>
          </c:if>
        </div>
      </div>

      <fieldset class="track-song">
        <legend>Píseň</legend>
        <c:set var="useExisting" value="${not empty draft.linkedSongId or not empty draft.sameNameSongId}"/>
        <c:set var="preselect" value="${not empty draft.linkedSongId ? draft.linkedSongId : draft.sameNameSongId}"/>
        <label class="track-choice"><input type="radio" name="song_mode" value="new"${useExisting ? '' : ' checked'}> Nová píseň</label>
        <div class="track-new">
          <label>Název písně <input name="song_name" value="<c:out value='${draft.songName}'/>"></label>
          <label>Rok <input name="year" type="number" min="1990" max="2100" value="${draft.year}"></label>
        </div>
        <label class="track-choice"><input type="radio" name="song_mode" value="existing"${useExisting ? ' checked' : ''}> K existující písni (např. remake nebo jiná verze videa)</label>
        <select name="song_id" class="track-existing">
          <c:forEach var="s" items="${songs}">
            <option value="${s.id}"${s.id == preselect ? ' selected' : ''}><c:out value="${s.name}"/><c:if test="${not empty s.year}"> (${s.year})</c:if></option>
          </c:forEach>
        </select>
      </fieldset>

      <label>Spotify (nepovinné) <input name="spotify" placeholder="odkaz na skladbu ze Spotify"></label>
      <label>Apple Music (nepovinné) <input name="apple" placeholder="odkaz na skladbu z Apple Music"></label>
      <label>Text písně česky (nepovinné, jde doplnit i později)
        <textarea name="lyrics" rows="10" placeholder="Každý řádek textu na nový řádek, sloky oddělené prázdným řádkem."></textarea>
      </label>
      <p class="text-dim">Překlady textu, obrázek v seznamu Texty a další věci doladíš na stránce písně, kam tě uložení přenese.</p>
      <div class="am-formend"><button type="submit" class="nd-btn main">Přidat píseň</button><a class="nd-btn" href="/admin/track">Zrušit</a></div>
    </form>
  </c:if>

  <c:if test="${empty draft}">
  <section class="admin-card am-form">
    <h3>Bez videa</h3>
    <p class="am-note">Založí píseň a otevře ti rovnou její texty.</p>
    <form method="post" action="/admin/lyrics" class="admin-form admin-form-cols ls-new">
      <input type="hidden" name="csrf" value="${csrf}">
      <input type="hidden" name="action" value="new_song">
      <label>Název písně <input name="name" required></label>
      <label>Rok <input name="year" type="number" min="1990" max="2100"></label>
      <div class="am-formend span-2"><button type="submit" class="nd-btn main">Založit píseň</button></div>
    </form>
  </section>

  <details class="admin-card am-form admin-manual" id="manual"<%= request.getParameter("manual") != null ? " open" : "" %>>
    <summary>Zvláštní případ: video z cizího kanálu <i class="fa-solid fa-chevron-down" aria-hidden="true"></i></summary>
    <p class="am-note">Třeba feat, který vyšel u někoho jiného, nebo píseň jen na Spotify.</p>
      <form method="post" action="/admin/video" class="admin-form admin-form-cols">
        <input type="hidden" name="csrf" value="${csrf}">
        <label class="span-2">Odkaz na YouTube nebo ID videa <input name="youtube_id" placeholder="https://www.youtube.com/watch?v=…"></label>
        <label>Název songu (vytvoří nebo propojí) <input name="song_name"></label>
        <label>Název videa (nepovinné – jinak z YouTube) <input name="title"></label>
        <label>Rok <input name="year" type="number" min="1900" max="2100"></label>
        <label>Napojit na text (lyric ID) <input name="lyric_id" type="number" min="1"></label>
        <div class="am-formend span-2"><button type="submit" class="nd-btn main">Uložit</button></div>
      </form>
  </details>
  </c:if>
</main>
<%@ include file="/includes/footer.jsp" %>
