<%@ include file="/includes/header.jsp" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib uri="http://java.sun.com/jsp/jstl/core" prefix="c" %>
<%-- Citáty na úvodu (web/admin/AdminQuotesServlet). Formulář: Nový citát (?new=1) nebo úprava (?edit=ID). --%>
<main class="admin-page">
  <%@ include file="/includes/admin-nav.jspf" %>
  <header class="am-head"><div><h2>Citáty</h2><p>Dva řádky z písně. Na úvodní stránce se při každé návštěvě vypálí jeden náhodný.</p></div><a class="nd-btn main" href="/admin/quotes?new=1"><i class="fa-solid fa-plus" aria-hidden="true"></i> Nový citát</a></header>
  <c:if test="${not empty param.msg}">
    <p class="admin-flash${param.msg == 'missing' ? ' error' : ''}">
      <c:choose>
        <c:when test="${param.msg == 'added'}">Citát je přidaný.</c:when>
        <c:when test="${param.msg == 'saved'}">Citát je uložený.</c:when>
        <c:when test="${param.msg == 'deleted'}">Citát je smazaný.</c:when>
        <c:otherwise>Vyber píseň a vyplň oba řádky.</c:otherwise>
      </c:choose>
    </p>
  </c:if>

  <c:if test="${not empty edit or param['new'] == '1' or param.msg == 'missing'}">
  <section class="admin-card am-form">
    <h3>${not empty edit ? 'Upravit citát' : 'Nový citát'}</h3>
    <form method="post" action="/admin/quotes" class="admin-form quote-form">
      <input type="hidden" name="csrf" value="${csrf}">
      <input type="hidden" name="action" value="${not empty edit ? 'save' : 'add'}">
      <c:if test="${not empty edit}"><input type="hidden" name="id" value="${edit.id}"></c:if>
      <label>Píseň
        <select name="song_id" required>
          <option value="">— vyber píseň —</option>
          <c:forEach var="s" items="${songs}"><option value="${s.id}"${s.id == (not empty edit ? edit.songId : param.song) ? ' selected' : ''}><c:out value="${s.name}"/></option></c:forEach>
        </select>
      </label>
      <label>1. řádek <input name="line1" maxlength="200" required value="<c:out value='${edit.line1}'/>"></label>
      <label>2. řádek <input name="line2" maxlength="200" required value="<c:out value='${edit.line2}'/>"></label>
      <p class="am-note">Uvozovky se přidají samy.</p>
      <div class="am-formend"><button type="submit" class="nd-btn main">Uložit citát</button><a class="nd-btn" href="/admin/quotes">Zrušit</a></div>
    </form>
  </section>
  </c:if>

  <div class="am-bar">
    <label class="am-search"><i class="fa-solid fa-magnifying-glass" aria-hidden="true"></i><input type="search" id="amSearch" placeholder="Hledat píseň nebo text…" aria-label="Hledat píseň nebo text"></label>
  </div>
  <div class="am-list">
    <c:forEach var="q" items="${quotes}">
      <article class="am-row" id="q${q.id}" data-name="<c:out value='${q.songName} ${q.line1} ${q.line2}'/>">
        <span class="am-thumb"><i class="fa-solid fa-music" aria-hidden="true"></i><c:if test="${not empty thumbs[q.songId]}"><img src="<c:out value='${thumbs[q.songId]}'/>" alt="" loading="lazy"></c:if></span>
        <a class="am-main" href="/admin/quotes?edit=${q.id}">
          <b><c:out value="${q.songName}"/></b>
          <span class="am-say">„<c:out value="${q.line1}"/><br><c:out value="${q.line2}"/>“</span>
        </a>
        <span class="am-act"><form method="post" action="/admin/quotes" class="quote-delete" onsubmit="return confirm('Smazat tenhle citát?')">
          <input type="hidden" name="csrf" value="${csrf}">
          <input type="hidden" name="action" value="delete">
          <input type="hidden" name="id" value="${q.id}">
          <button type="submit" class="am-ib del" title="Smazat" aria-label="Smazat citát: <c:out value='${q.songName}'/>"><i class="fa-solid fa-trash" aria-hidden="true"></i></button>
        </form></span>
      </article>
    </c:forEach>
  </div>
  <p class="am-none" id="amNone" hidden>Nic takového tu není.</p>
</main>
<%@ include file="/includes/admin-list.jspf" %>
<%@ include file="/includes/footer.jsp" %>
