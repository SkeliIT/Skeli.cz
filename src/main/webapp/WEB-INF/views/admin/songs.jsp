<%@ include file="/includes/header.jsp" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib uri="http://java.sun.com/jsp/jstl/core" prefix="c" %>
<%-- Písně (web/admin/AdminSongsServlet): seznam všech písní, u každé slovem, co jí chybí. Společné prvky .am-* jsou v css/admin.css. --%>
<main class="admin-page">
  <%@ include file="/includes/admin-nav.jspf" %>
  <header class="am-head"><div><h2>Písně</h2><p>Klikni na píseň a uprav u ní všechno.</p></div><a class="nd-btn main" href="/admin/track"><i class="fa-solid fa-plus" aria-hidden="true"></i> Přidat píseň</a></header>
  <% if ("1".equals(request.getParameter("deleted"))) { %><p class="admin-flash"><i class="fa-solid fa-circle-check" aria-hidden="true"></i> Píseň je smazaná. 30 dní ji najdeš v Koši (Provoz → Záznam změn a koš).</p><% } %>
  <c:if test="${not empty param.msg}"><p class="admin-flash"><c:out value="${param.msg}"/></p></c:if>
  <div class="am-bar">
    <label class="am-search"><i class="fa-solid fa-magnifying-glass" aria-hidden="true"></i><input type="search" id="amSearch" placeholder="Hledat píseň…" aria-label="Hledat píseň"></label>
    <div class="am-chips" id="amFilter" role="group" aria-label="Filtr">
      <button type="button" class="on" data-f="all" aria-pressed="true">Všechny <b></b></button>
      <button type="button" data-f="lack" aria-pressed="false">Něco chybí <b></b></button>
      <button type="button" data-f="done" aria-pressed="false">Hotové <b></b></button>
    </div>
  </div>
  <div class="am-list">
    <c:forEach var="song" items="${songs}">
      <article class="am-row" data-name="<c:out value='${song.name}'/>" data-f="${song.complete ? 'done' : 'lack'}">
        <span class="am-thumb"><i class="fa-solid fa-music" aria-hidden="true"></i><c:if test="${not empty thumbs[song.id]}"><img src="<c:out value='${thumbs[song.id]}'/>" alt="" loading="lazy"></c:if></span>
        <a class="am-main" href="/admin/song?uuid=${song.uuid}">
          <b><c:out value="${song.name}"/></b>
          <small>${song.year != null ? song.year : 'bez roku'}${song.collab ? ' · spolupráce' : ''}</small>
          <span class="am-tags"><c:if test="${song.complete}"><span class="am-tag ok">hotovo</span></c:if><c:forEach var="m" items="${song.missing}"><span class="am-tag miss">${m}</span></c:forEach></span>
        </a>
        <span class="am-act"><c:if test="${not empty song.uuid and song.hasLyrics}"><a class="am-ib" href="/cs/song/${song.uuid}" target="_blank" rel="noopener" title="Otevřít na webu" aria-label="Otevřít na webu: <c:out value='${song.name}'/>"><i class="fa-solid fa-arrow-up-right-from-square" aria-hidden="true"></i></a></c:if></span>
      </article>
    </c:forEach>
  </div>
  <p class="am-none" id="amNone" hidden>Nic takového tu není.</p>
</main>
<%@ include file="/includes/admin-list.jspf" %>
<%@ include file="/includes/footer.jsp" %>
