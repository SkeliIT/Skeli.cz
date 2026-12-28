<%@ include file="/includes/header.jsp" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib uri="http://java.sun.com/jsp/jstl/core" prefix="c" %>
<%@ page import="java.util.List, com.github.skeliit.web.admin.AdminLyricsServlet.SongRow, com.github.skeliit.web.admin.AdminLyricsServlet.VideoRow" %>
<%-- Texty: co u písní chybí. Samotné texty se upravují u písně v záložce Texty (/admin/song#texty); dole videa bez písně. --%>
<%
  @SuppressWarnings("unchecked") List<SongRow> songs = (List<SongRow>) request.getAttribute("songs");
  @SuppressWarnings("unchecked") List<VideoRow> videos = (List<VideoRow>) request.getAttribute("videos");
  @SuppressWarnings("unchecked") java.util.Map<Integer, String> thumbs = (java.util.Map<Integer, String>) request.getAttribute("thumbs");
%>
<main class="admin-page">
  <%@ include file="/includes/admin-nav.jspf" %>
  <header class="am-head"><div><h2>Texty</h2><p>Text má být ve všech 5 jazycích. Klikni na píseň a otevřeš rovnou její texty.</p></div></header>
  <% if ("1".equals(request.getParameter("hidden"))) { %><p class="admin-flash"><i class="fa-solid fa-circle-check" aria-hidden="true"></i> Video je smazané z webu a synchronizace z YouTube ho už nevrátí. 30 dní ho najdeš v Koši.</p><% } %>
  <% if ("1".equals(request.getParameter("error"))) { %><p class="admin-flash error">Něco chybí, zkus to znovu.</p><% } %>
  <div class="am-bar">
    <label class="am-search"><i class="fa-solid fa-magnifying-glass" aria-hidden="true"></i><input type="search" id="amSearch" placeholder="Hledat píseň…" aria-label="Hledat píseň"></label>
    <div class="am-chips" id="amFilter" role="group" aria-label="Filtr">
      <button type="button" class="on" data-f="all" aria-pressed="true">Všechny <b></b></button>
      <button type="button" data-f="part" aria-pressed="false">Chybí překlad <b></b></button>
      <button type="button" data-f="none" aria-pressed="false">Bez textu <b></b></button>
      <button type="button" data-f="done" aria-pressed="false">Hotové <b></b></button>
    </div>
  </div>
  <div class="am-list">
    <% for (SongRow s : songs) { String sum = s.getLangSummary(), name = com.github.skeliit.WebUtils.escapeHtml(s.name), pic = thumbs.get(s.id); boolean done = "všech 5 jazyků".equals(sum), none = "bez textu".equals(sum); %>
    <article class="am-row" data-name="<%= name %>" data-f="<%= done ? "done" : none ? "none" : "part" %>">
      <span class="am-thumb"><i class="fa-solid fa-music" aria-hidden="true"></i><% if (pic != null) { %><img src="<%= com.github.skeliit.WebUtils.escapeHtml(pic) %>" alt="" loading="lazy"><% } %></span>
      <a class="am-main" href="/admin/song?id=<%= s.id %>#texty">
        <b><%= name %></b>
        <small><%= s.year == null ? "bez roku" : s.year %></small>
        <span class="am-tags"><span class="am-tag <%= done ? "ok" : "miss" %>"><%= sum %></span></span>
      </a>
      <span class="am-act"></span>
    </article>
    <% } %>
  </div>
  <p class="am-none" id="amNone" hidden>Nic takového tu není.</p>

  <% if (!videos.isEmpty()) { %>
  <h3 class="am-sub">Videa bez písně</h3>
  <p class="am-note">Jsou na YouTube, ale nepatří k žádné písni. Udělej z videa píseň, nebo ho smaž.</p>
  <div class="am-group">
    <% for (VideoRow v : videos) { String vid = com.github.skeliit.WebUtils.escapeHtml(v.youtubeId), vtitle = com.github.skeliit.WebUtils.escapeHtml(v.title); %>
    <article class="am-row am-row-two">
      <span class="am-thumb"><i class="fa-solid fa-film" aria-hidden="true"></i><img src="/yt-thumb/<%= vid %>/mqdefault.jpg" alt="" loading="lazy"></span>
      <div class="am-main"><b><%= vtitle %></b><span class="am-tags"><span class="am-tag miss">bez písně</span></span></div>
      <span class="am-act">
        <form method="post" action="/admin/lyrics" class="ls-video"><input type="hidden" name="csrf" value="${csrf}">
          <input type="hidden" name="action" value="from_video"><input type="hidden" name="youtube_id" value="<%= vid %>">
          <button type="submit" class="nd-btn"><i class="fa-solid fa-plus" aria-hidden="true"></i> Udělat píseň</button></form>
        <form method="post" action="/admin/lyrics" class="ls-video-hide" onsubmit="return confirm('Smazat tohle video z webu i z databáze? 30 dní ho najdeš v Koši.')"><input type="hidden" name="csrf" value="${csrf}">
          <input type="hidden" name="action" value="hide_video"><input type="hidden" name="youtube_id" value="<%= vid %>">
          <button type="submit" class="am-ib del" title="Smazat video" aria-label="Smazat video: <%= vtitle %>"><i class="fa-solid fa-trash" aria-hidden="true"></i></button></form>
      </span>
    </article>
    <% } %>
  </div>
  <% } %>
</main>
<%@ include file="/includes/admin-list.jspf" %>
<%@ include file="/includes/footer.jsp" %>
