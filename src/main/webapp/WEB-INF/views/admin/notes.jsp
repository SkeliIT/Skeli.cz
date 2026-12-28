<%@ include file="/includes/header.jsp" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib uri="http://java.sun.com/jsp/jstl/core" prefix="c" %>
<%-- Poznámky u písní (web/admin/AdminNotesServlet). Formulář se otevře tlačítkem Nová poznámka (?new=1) nebo úpravou (?song=ID). --%>
<main class="admin-page">
  <%@ include file="/includes/admin-nav.jspf" %>
  <header class="am-head"><div><h2>Poznámky</h2><p>Krátký vzkaz pod fotkou nebo videem, třeba „Videoklip už brzy na YouTube“. Každá píseň má jeden.</p></div><a class="nd-btn main" href="/admin/notes?new=1"><i class="fa-solid fa-plus" aria-hidden="true"></i> Nová poznámka</a></header>
  <c:if test="${not empty param.msg}">
    <p class="admin-flash${param.msg == 'saved' or param.msg == 'deleted' ? '' : ' error'}">
      <c:choose>
        <c:when test="${param.msg == 'saved'}">Poznámka je uložená.</c:when>
        <c:when test="${param.msg == 'deleted'}">Poznámka je smazaná.</c:when>
        <c:when test="${param.msg == 'bad_date'}">Datum se nepodařilo přečíst, nic se neuložilo.</c:when>
        <c:otherwise>Vyber píseň a napiš aspoň český text.</c:otherwise>
      </c:choose>
    </p>
  </c:if>

  <c:if test="${note.songId > 0 or param['new'] == '1' or param.msg == 'missing' or param.msg == 'bad_date'}">
  <section class="admin-card am-form">
    <h3>${note.songId > 0 ? 'Upravit poznámku' : 'Nová poznámka'}</h3>
    <form method="post" action="/admin/notes" class="admin-form note-form">
      <input type="hidden" name="csrf" value="${csrf}">
      <input type="hidden" name="action" value="save">
      <label>Píseň
        <select name="song_id" required>
          <option value="">— vyber píseň —</option>
          <c:forEach var="s" items="${songs}"><option value="${s.id}"${s.id == note.songId ? ' selected' : ''}><c:out value="${s.name}"/></option></c:forEach>
        </select>
      </label>
      <label>Text česky (nejvýš 80 znaků)
        <input name="text_cs" maxlength="80" required value="<c:out value='${note.textCs}'/>" placeholder="Videoklip už brzy na YouTube">
      </label>
      <p class="text-dim note-form-hint">Překlady. Když některý necháš prázdný, ukáže se v tom jazyce čeština.</p>
      <div class="note-form-langs">
        <label>EN <input name="text_en" maxlength="80" value="<c:out value='${note.textEn}'/>"></label>
        <label>DE <input name="text_de" maxlength="80" value="<c:out value='${note.textDe}'/>"></label>
        <label>UK <input name="text_uk" maxlength="80" value="<c:out value='${note.textUk}'/>"></label>
        <label>VI <input name="text_vi" maxlength="80" value="<c:out value='${note.textVi}'/>"></label>
      </div>
      <fieldset class="note-form-places">
        <legend>Kde se má ukázat</legend>
        <label><input type="checkbox" name="show_song"${note.showSong ? ' checked' : ''}> Na stránce písně</label>
        <label><input type="checkbox" name="show_lyrics"${note.showLyrics ? ' checked' : ''}> V Textech</label>
        <label><input type="checkbox" name="show_music"${note.showMusic ? ' checked' : ''}> Na Hudbě</label>
      </fieldset>
      <label>Sundat po tomhle dni (nepovinné)
        <input type="date" name="until" value="${note.until}">
      </label>
      <div class="am-formend"><button type="submit" class="nd-btn main">Uložit poznámku</button><a class="nd-btn" href="/admin/notes">Zrušit</a></div>
    </form>
  </section>
  </c:if>

  <div class="am-bar">
    <label class="am-search"><i class="fa-solid fa-magnifying-glass" aria-hidden="true"></i><input type="search" id="amSearch" placeholder="Hledat píseň nebo text…" aria-label="Hledat píseň nebo text"></label>
    <div class="am-chips" id="amFilter" role="group" aria-label="Filtr">
      <button type="button" class="on" data-f="all" aria-pressed="true">Všechny <b></b></button>
      <button type="button" data-f="live" aria-pressed="false">Na webu <b></b></button>
      <button type="button" data-f="old" aria-pressed="false">Už neplatí <b></b></button>
    </div>
  </div>
  <div class="am-list">
    <c:forEach var="n" items="${notes}">
      <article class="am-row" data-name="<c:out value='${n.songName} ${n.textCs}'/>" data-f="${n.expired ? 'old' : 'live'}">
        <span class="am-thumb"><i class="fa-solid fa-music" aria-hidden="true"></i><c:if test="${not empty thumbs[n.songId]}"><img src="<c:out value='${thumbs[n.songId]}'/>" alt="" loading="lazy"></c:if></span>
        <a class="am-main" href="/admin/notes?song=${n.songId}">
          <b><c:out value="${n.songName}"/></b>
          <span class="am-say">„<c:out value="${n.textCs}"/>“</span>
          <span class="am-tags"><span class="am-tag${n.expired ? ' miss' : ' ok'}">${n.expired ? 'už neplatí' : 'na webu'}</span><span class="am-tag"><c:out value="${n.places}"/></span><c:if test="${not empty n.until}"><span class="am-tag">do ${n.until}</span></c:if></span>
        </a>
        <span class="am-act"><form method="post" action="/admin/notes" onsubmit="return confirm('Smazat tuhle poznámku?');">
          <input type="hidden" name="csrf" value="${csrf}">
          <input type="hidden" name="action" value="delete">
          <input type="hidden" name="song_id" value="${n.songId}">
          <button type="submit" class="am-ib del" title="Smazat" aria-label="Smazat: <c:out value='${n.songName}'/>"><i class="fa-solid fa-trash" aria-hidden="true"></i></button>
        </form></span>
      </article>
    </c:forEach>
  </div>
  <p class="am-none" id="amNone" hidden>Žádná poznámka tu není.</p>
</main>
<%@ include file="/includes/admin-list.jspf" %>
<%@ include file="/includes/footer.jsp" %>
