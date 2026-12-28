<%@ include file="/includes/header.jsp" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib uri="http://java.sun.com/jsp/jstl/core" prefix="c" %>
<%-- Úprava písně (web/admin/AdminSongDetailServlet): všechno o jedné písni v šesti záložkách Základ · Texty · Obrázky ·
     Videa · Karaoke · Premiéra. Otevřenou záložku říká adresa (#texty), přepínání je ve skriptu dole. Vzhled = společné
     prvky .am-* z css/admin.css. --%>
<main class="admin-page admin-song-page">
  <%@ include file="/includes/admin-nav.jspf" %>
  <p class="am-back"><a href="/admin/songs"><i class="fa-solid fa-arrow-left" aria-hidden="true"></i> Písně</a></p>

  <c:if test="${not empty param.msg}">
    <c:set var="msgBad" value="${param.msg.startsWith('bad_') or param.msg.startsWith('no_') or param.msg == 'has_lyrics' or param.msg == 'confirm_delete' or param.msg == 'translate_failed' or param.msg == 'seo_slug_taken' or param.msg == 'too_large' or param.msg == 'invalid_image' or param.msg == 'csrf'}"/>
    <p class="admin-flash${msgBad ? ' error' : ''}" role="status">
      <c:choose>
        <c:when test="${param.msg == 'saved'}">Uloženo.</c:when>
        <c:when test="${param.msg == 'track_added'}">Track přidán. Teď můžeš doplnit překlady textu a obrázek.</c:when>
        <c:when test="${param.msg == 'video_linked'}">YouTube video napojeno.</c:when>
        <c:when test="${param.msg == 'video_unlinked'}">YouTube video odpojeno.</c:when>
        <c:when test="${param.msg == 'video_deleted'}">Video je smazané z celého webu a synchronizace z YouTube ho už nevrátí.</c:when>
        <c:when test="${param.msg == 'release_saved'}">Premiéra uložená – na webu běží odpočet.</c:when>
        <c:when test="${param.msg == 'release_cleared'}">Premiéra zrušená.</c:when>
        <c:when test="${param.msg == 'switch_saved'}">Vypínače sálu uložené – diváci to uvidí do pár vteřin.</c:when>
        <c:when test="${param.msg == 'premiere_video_saved'}">Video k premiéře uložené. Na webu ho do premiéry nikdo neuvidí.</c:when>
        <c:when test="${param.msg == 'premiere_video_cleared'}">Video k premiéře odebrané.</c:when>
        <c:when test="${param.msg == 'bad_release'}">Datum a čas premiéry se nepodařilo přečíst.</c:when>
        <c:when test="${param.msg == 'text_deleted'}">Text smazaný. 30 dní ho najdeš v Koši (Systém → Záznam změn a koš).</c:when>
        <c:when test="${param.msg == 'help_saved'}">Výzva k pomoci s textem uložena.</c:when>
        <c:when test="${param.msg == 'help_deleted'}">Text od návštěvníka smazán.</c:when>
        <c:when test="${param.msg == 'confirm_delete'}">Pro smazání písně zaškrtni potvrzení.</c:when>
        <c:when test="${param.msg == 'has_lyrics'}">Píseň má text – nejdřív ho smaž v editoru textů (Smazat text), pak půjde smazat i píseň.</c:when>
        <c:when test="${param.msg == 'preview_saved'}">Náhledový obrázek uložen.</c:when>
        <c:when test="${param.msg == 'preview_deleted'}">Náhledový obrázek smazán.</c:when>
        <c:when test="${param.msg == 'art_saved'}">Obrázek v seznamu Texty uložen.</c:when>
        <c:when test="${param.msg == 'poster_saved'}">Posun obrázku v Diskografii uložen.</c:when>
        <c:when test="${param.msg == 'disco_saved'}">Obrázek v Diskografii uložen.</c:when>
        <c:when test="${param.msg == 'bad_art'}">Pozici obrázku se nepodařilo přečíst – zkus to znovu.</c:when>
        <c:when test="${param.msg == 'bad_youtube'}">Neplatné YouTube ID / URL.</c:when>
        <c:when test="${param.msg == 'bad_name'}">Název písně je povinný.</c:when>
        <c:when test="${param.msg == 'locale_saved'}">Překlad / SEO uloženo.</c:when>
        <c:when test="${param.msg == 'translated'}">Přeloženo.</c:when>
        <c:when test="${param.msg == 'no_translator'}">Automatický překlad není zapnutý.</c:when>
        <c:when test="${param.msg == 'no_cs_source'}">Nejdřív ulož český text.</c:when>
        <c:when test="${param.msg == 'translate_failed'}">Překlad selhal.</c:when>
        <c:when test="${param.msg == 'bad_seo_slug'}">Krátká adresa smí mít jen malá písmena bez háčků, číslice a pomlčky (např. musis-odejit).</c:when>
        <c:when test="${param.msg == 'seo_slug_taken'}">Tento SEO alias už v tomto jazyce používá jiná píseň.</c:when>
        <c:when test="${param.msg == 'no_file'}">Nebyl vybrán žádný soubor.</c:when>
        <c:when test="${param.msg == 'too_large'}">Soubor je příliš velký (max 20&nbsp;MB).</c:when>
        <c:when test="${param.msg == 'csrf'}">Stránka byla otevřená moc dlouho. Obnov ji a zkus to znovu.</c:when>
        <c:when test="${param.msg == 'invalid_image'}">Neplatný obrázek.</c:when>
        <c:otherwise><c:out value="${param.msg}"/></c:otherwise>
      </c:choose>
    </p>
  </c:if>

  <header class="song-top">
    <span class="am-thumb song-top-pic"><i class="fa-solid fa-music" aria-hidden="true"></i><c:choose>
      <c:when test="${not empty rowArt}"><img src="<c:out value='${rowArt}'/>" alt=""></c:when>
      <c:when test="${not empty song.previewImageUrl}"><img src="<c:out value='${song.previewImageUrl}'/>" alt=""></c:when>
    </c:choose></span>
    <div class="song-top-text">
      <h2><c:out value="${song.name}"/></h2>
      <p>${song.year}<c:if test="${song.collab}">${not empty song.year ? ' · ' : ''}spolupráce</c:if></p>
      <%-- co chybí, slovem; ťuknutí otevře záložku, kde se to doplní --%>
      <div class="am-tags">
        <c:if test="${empty missing}"><span class="am-tag ok">hotovo</span></c:if>
        <c:forEach var="m" items="${missing}"><a class="am-tag miss" href="#${m.contains('text') ? 'texty' : m.contains('YouTube') ? 'videa' : 'zaklad'}">${m}</a></c:forEach>
        <c:if test="${not empty premiere and not premiere.out}"><a class="am-tag" href="#premiere">premiéra ${premiere.when}</a></c:if>
      </div>
    </div>
    <div class="song-top-act">
      <c:if test="${not empty song.uuid}"><a class="nd-btn" href="<c:out value='${song.publicPath}'/>" target="_blank" rel="noopener"><i class="fa-solid fa-arrow-up-right-from-square" aria-hidden="true"></i> Otevřít na webu</a></c:if>
      <c:if test="${not empty publicSongUrl}">
        <code id="song-share-url" hidden><c:out value="${publicSongUrl}"/></code>
        <button type="button" id="song-share-copy" class="nd-btn"><i class="fa-regular fa-copy" aria-hidden="true"></i> Kopírovat odkaz</button>
        <span id="song-share-copied" class="song-uuid-copied" role="status" hidden>Zkopírováno</span>
      </c:if>
    </div>
  </header>

  <nav class="song-tabs" role="tablist" aria-label="Části písně">
    <button type="button" role="tab" data-tab="zaklad" aria-controls="zaklad">Základ</button>
    <button type="button" role="tab" data-tab="texty" aria-controls="texty">Texty</button>
    <button type="button" role="tab" data-tab="obrazky" aria-controls="obrazky">Obrázky</button>
    <button type="button" role="tab" data-tab="videa" aria-controls="videa">Videa</button>
    <button type="button" role="tab" data-tab="karaoke" aria-controls="karaoke">Karaoke</button>
    <button type="button" role="tab" data-tab="premiere" aria-controls="premiere">Premiéra</button>
  </nav>

  <%-- ===== Základ ===== --%>
  <div class="song-tab-panel" id="zaklad" role="tabpanel">
    <section class="admin-card am-form">
      <h3>Píseň</h3>
      <form method="post" action="/admin/song" class="admin-form">
          <input type="hidden" name="csrf" value="${csrf}">
          <input type="hidden" name="id" value="${song.id}">
          <input type="hidden" name="action" value="save">
        <div class="song-two">
          <label>Název
            <input name="name" value="<c:out value='${song.name}'/>" required>
          </label>
          <label>Rok
            <input name="year" type="number" min="1900" max="2100" value="${song.year != null ? song.year : ''}">
          </label>
        </div>
        <%-- spolupráce = cizí track, kde hostuju: web ji řadí až za moje skladby (Hudba a Texty ji mají v části Spolupráce) --%>
        <input type="hidden" name="collab_form" value="1">
        <label class="admin-check"><input type="checkbox" name="collab" value="1" ${song.collab ? 'checked' : ''}> Spolupráce (cizí track, kde hostuju)</label>
        <p class="am-note">Spolupráce se na webu ukazují až za mými skladbami a nikdy nejsou na úvodu jako „Nový song“.</p>
        <div class="song-half">
          <label>Spotify <small>odkaz na skladbu nebo její ID</small>
            <input name="spotify_id" value="<c:out value='${song.spotifyId}'/>" placeholder="https://open.spotify.com/track/…" autocomplete="off">
          </label>
          <label>Apple Music <small>odkaz na skladbu nebo její ID</small>
            <input name="apple_music_id" value="<c:out value='${song.appleMusicId}'/>" placeholder="https://music.apple.com/…" autocomplete="off">
          </label>
        </div>
        <c:if test="${not empty song.spotifyId or not empty song.appleMusicId}">
          <p class="song-links">Vyzkoušet uložené:
            <c:if test="${not empty song.spotifyId}"><a href="https://open.spotify.com/track/<c:out value='${song.spotifyId}'/>" target="_blank" rel="noopener">Spotify ↗</a></c:if>
            <c:if test="${not empty song.appleMusicId}"><a href="https://music.apple.com/song/<c:out value='${song.appleMusicId}'/>" target="_blank" rel="noopener">Apple Music ↗</a></c:if>
          </p>
        </c:if>
        <div class="am-formend"><button type="submit" class="nd-btn main">Uložit</button></div>
      </form>
    </section>

    <%-- poznámka a citáty se dál upravují na svých stránkách, tady je vidět, co píseň má --%>
    <h3 class="am-sub">Poznámka a citáty</h3>
    <div class="am-list song-list">
      <article class="am-row">
        <span class="am-thumb"><i class="fa-solid fa-pen-nib" aria-hidden="true"></i></span>
        <a class="am-main" href="/admin/notes?song=${song.id}">
          <b>Poznámka</b>
          <c:choose>
            <c:when test="${empty songNote}"><small>Žádná. Krátký vzkaz pod fotkou nebo videem, třeba „Videoklip už brzy“.</small></c:when>
            <c:otherwise><small><c:out value="${songNote.textCs}"/></small>
              <span class="am-tags"><span class="am-tag${songNote.expired ? '' : ' ok'}">${songNote.expired ? 'už neplatí' : 'na webu'}</span></span></c:otherwise>
          </c:choose>
        </a>
        <span class="am-act"><i class="fa-solid fa-${empty songNote ? 'plus' : 'pen'}" aria-hidden="true"></i></span>
      </article>
      <c:forEach var="q" items="${songQuotes}">
      <article class="am-row">
        <span class="am-thumb"><i class="fa-solid fa-quote-left" aria-hidden="true"></i></span>
        <a class="am-main" href="/admin/quotes?edit=${q.id}"><b><c:out value="${q.line1}"/></b><small><c:out value="${q.line2}"/></small></a>
        <span class="am-act"><i class="fa-solid fa-pen" aria-hidden="true"></i></span>
      </article>
      </c:forEach>
      <article class="am-row">
        <span class="am-thumb"><i class="fa-solid fa-quote-left" aria-hidden="true"></i></span>
        <a class="am-main" href="/admin/quotes?new=1&amp;song=${song.id}"><b>Přidat citát</b><small>Dva řádky z textu, které se střídají na úvodu.</small></a>
        <span class="am-act"><i class="fa-solid fa-plus" aria-hidden="true"></i></span>
      </article>
    </div>

    <%-- technické údaje (pro mě / pro bratra): schované, ať nepletou --%>
    <details class="admin-card am-form song-fold">
      <summary>Technické údaje</summary>
      <p class="song-uuid-row">
        <span class="text-dim">UUID</span>
        <code id="song-uuid" class="song-uuid"><c:out value="${song.uuid}"/></code>
        <button type="button" id="song-uuid-copy" class="am-ib" title="Kopírovat UUID" aria-label="Kopírovat UUID"><i class="fa-regular fa-copy"></i></button>
        <span id="song-uuid-copied" class="song-uuid-copied" role="status" hidden>Zkopírováno</span>
        <span class="text-dim">Číslo v databázi: ${song.id}</span>
      </p>
    </details>

    <%-- smazání písně: až když nemá text (ten se maže zvlášť, aby nezmizel omylem); její videa zůstanou bez písně --%>
    <section class="admin-card am-form admin-danger">
      <h3>Smazat píseň</h3>
      <c:choose>
        <c:when test="${lyricLangs > 0}">
          <p class="am-note">Píseň má text (počet jazyků: ${lyricLangs}). Aby nezmizel omylem, smaž ho nejdřív v záložce <a href="#texty">Texty</a>, u každého jazyka zvlášť. Videa smažeš v záložce <a href="#videa">Videa</a>.</p>
        </c:when>
        <c:otherwise>
          <p class="am-note">Smaže píseň <b><c:out value="${song.name}"/></b>. Její videa zůstanou na webu jako videa bez písně. Když mají zmizet taky, smaž je předtím v záložce <a href="#videa">Videa</a>.</p>
          <form method="post" action="/admin/song" class="admin-form">
          <input type="hidden" name="csrf" value="${csrf}">
          <input type="hidden" name="id" value="${song.id}">
          <input type="hidden" name="action" value="delete_song">
            <label class="admin-check"><input type="checkbox" name="confirm" value="ANO" required> Opravdu smazat tuhle píseň</label>
            <div class="am-formend"><button type="submit" class="nd-btn del"><i class="fa-solid fa-trash" aria-hidden="true"></i> Smazat píseň</button></div>
          </form>
        </c:otherwise>
      </c:choose>
    </section>
  </div>

  <%-- ===== Texty ===== --%>
  <div class="song-tab-panel" id="texty" role="tabpanel" hidden>
    <section class="admin-card am-form">
      <h3>Texty a překlady</h3>
      <div class="am-chips locale-tabs" id="locale-tabs" role="group" aria-label="Jazyk textu">
        <c:forEach var="lang" items="${langs}">
          <c:set var="langOn" value="${param.tab == lang || (empty param.tab && lang == 'cs')}"/>
          <button type="button" class="locale-tab${langOn ? ' on' : ''}" data-lang="${lang}" aria-pressed="${langOn}">${lang == 'cs' ? 'Čeština' : lang == 'en' ? 'Angličtina' : lang == 'de' ? 'Němčina' : lang == 'uk' ? 'Ukrajinština' : 'Vietnamština'}<c:if test="${empty locales[lang].words}"> <span class="locale-miss">chybí</span></c:if></button>
        </c:forEach>
      </div>
      <c:forEach var="lang" items="${langs}">
        <c:set var="loc" value="${locales[lang]}"/>
        <c:set var="songUrl" value="/${lang}/song/${empty loc.seoSlug ? song.uuid : loc.seoSlug}"/>
        <div class="locale-panel${param.tab == lang || (empty param.tab && lang == 'cs') ? '' : ' hidden'}" data-panel="${lang}">
          <c:if test="${lang != 'cs' and translatorReady}">
            <form method="post" action="/admin/song" class="translate-form song-line">
          <input type="hidden" name="csrf" value="${csrf}">
          <input type="hidden" name="id" value="${song.id}">
          <input type="hidden" name="action" value="translate_locale">
              <input type="hidden" name="lang" value="${lang}">
              <button type="submit" class="nd-btn">Přeložit z češtiny (<c:out value="${translatorName}"/>)</button>
              <label class="admin-check"><input type="checkbox" name="overwrite" value="1"> přepsat, co už tu je</label>
            </form>
          </c:if>
          <form method="post" action="/admin/song" class="admin-form">
          <input type="hidden" name="csrf" value="${csrf}">
          <input type="hidden" name="id" value="${song.id}">
          <input type="hidden" name="action" value="save_locale">
            <input type="hidden" name="lang" value="${lang}">
            <label>Text písně
              <textarea name="words" rows="16" lang="${lang}"><c:out value="${loc.words}"/></textarea>
            </label>
            <label>Krátká adresa <small>nepovinné, jen malá písmena bez háčků, číslice a pomlčky</small>
              <input name="seo_slug" value="<c:out value='${loc.seoSlug}'/>" pattern="[a-z0-9]+(?:-[a-z0-9]+)*" maxlength="120" placeholder="musis-odejit" autocomplete="off">
            </label>
            <p class="song-links"><a href="<c:out value='${songUrl}'/>" target="_blank" rel="noopener"><c:out value="${songUrl}"/> ↗</a></p>
            <label>Popis pro Google <small>nepovinné, nejvýš 320 znaků</small>
              <textarea name="meta_description" rows="3" maxlength="320" lang="${lang}"><c:out value="${loc.metaDescription}"/></textarea>
            </label>
            <div class="am-formend"><button type="submit" class="nd-btn main">Uložit text</button></div>
          </form>
          <%-- smazat text v tomhle jazyce (i s komentáři pod ním); 30 dní ho jde vrátit z Koše --%>
          <c:if test="${not empty loc.words}">
            <form method="post" action="/admin/song" class="lyrics-delete" onsubmit="return confirm('Smazat text ${lang} i s komentáři? 30 dní ho najdeš v Koši.');">
          <input type="hidden" name="csrf" value="${csrf}">
          <input type="hidden" name="id" value="${song.id}">
          <input type="hidden" name="action" value="delete_text">
              <input type="hidden" name="lang" value="${lang}">
              <button type="submit" class="nd-btn del"><i class="fa-solid fa-trash" aria-hidden="true"></i> Smazat text v tomhle jazyce</button>
            </form>
          </c:if>
        </div>
      </c:forEach>
      <c:if test="${not translatorReady}"><p class="am-note song-foot">Automatický překlad není zapnutý, překlady píšeme ručně.</p></c:if>
    </section>

    <%-- „Hledáme pomoc s textem“: karta pod textem žádá návštěvníky o chybějící kus (Kevin na ni upozorní).
         Otevřené, jen když je výzva zapnutá nebo něco přišlo; jinak se rozbalí ťuknutím. --%>
    <details class="admin-card am-form song-fold" id="lyric-help"${helpOn or not empty helpSent ? ' open' : ''}>
      <summary>Hledáme pomoc s textem <span class="am-tag${helpOn ? ' ok' : ''}">${helpOn ? 'zapnuto' : 'vypnuto'}</span><c:if test="${not empty helpSent}"> <span class="am-tag miss">poslané texty: ${helpSent.size()}</span></c:if></summary>
      <p class="am-note">Když v textu chybí kus (třeba cizí jazyk hostů), objeví se pod písní karta, kam ho návštěvníci můžou napsat. Kevin na ni upozorní. Co pošlou, uvidíš jen tady, na web nic nejde samo.</p>
      <form method="post" action="/admin/song" class="admin-form">
          <input type="hidden" name="csrf" value="${csrf}">
          <input type="hidden" name="id" value="${song.id}">
          <input type="hidden" name="action" value="save_help">
        <label class="admin-check"><input type="checkbox" name="help_on" value="on" ${helpOn ? 'checked' : ''}> Zobrazit výzvu u písně</label>
        <div class="song-half">
          <label>Jazyk chybějící části
            <select name="help_lang">
              <c:forEach var="hl" items="${['es','en','de','fr','it','pt','pl','sk','uk','ru','vi']}">
                <option value="${hl}" ${hl == helpLangCode ? 'selected' : ''}>${hl}</option>
              </c:forEach>
            </select>
          </label>
          <label>Ve videu od <small>minuty:sekundy</small>
            <input name="help_from" value="<c:out value='${helpFromText}'/>" placeholder="2:15" inputmode="numeric">
          </label>
        </div>
        <div class="am-formend"><button type="submit" class="nd-btn main">Uložit výzvu</button></div>
      </form>
      <h4>Co návštěvníci poslali</h4>
      <c:if test="${empty helpSent}"><p class="am-none">Zatím nic.</p></c:if>
      <c:forEach var="h" items="${helpSent}">
        <article class="help-sent">
          <p class="help-sent-meta"><c:out value="${empty h.username ? 'Nepřihlášený návštěvník' : h.username}"/> · ${h.when}</p>
          <pre class="help-sent-text"><c:out value="${h.message}"/></pre>
          <form method="post" action="/admin/song" onsubmit="return confirm('Smazat tenhle text? (Až ho máš přepsaný do písně.)');">
          <input type="hidden" name="csrf" value="${csrf}">
          <input type="hidden" name="id" value="${song.id}">
          <input type="hidden" name="action" value="delete_help">
            <input type="hidden" name="help_id" value="${h.id}">
            <button type="submit" class="nd-btn del"><i class="fa-solid fa-trash" aria-hidden="true"></i> Hotovo, smazat</button>
          </form>
        </article>
      </c:forEach>
    </details>
  </div>

  <%-- ===== Obrázky: jeden hlavní obrázek pro Hudbu, Texty i ikonku v Karaoke (sloupec songs.disco_image), pod ním posun
       zvlášť pro každé místo, dole obrázek pro sdílení odkazu. Přehled všech písní: /admin/disco. ===== --%>
  <div class="song-tab-panel" id="obrazky" role="tabpanel" hidden>
    <section class="admin-card song-card" id="disco-art">
      <h3>Hlavní obrázek</h3>
      <p class="am-note">Použije se všude: karta na Hudbě, řádek v Textech a ikonka v Karaoke. <a href="/admin/disco">Obrázky všech písní</a></p>
      <form method="post" action="/admin/song" class="disco-src">
        <input type="hidden" name="csrf" value="${csrf}">
        <input type="hidden" name="id" value="${song.id}">
        <input type="hidden" name="action" value="save_disco_src">
        <div class="disco-src-grid">
          <label class="disco-src-tile"><input type="radio" name="src" value="" ${empty discoImage ? 'checked' : ''}>
            <span class="disco-src-img"><c:if test="${not empty discoAuto}"><img src="<c:out value='${discoAuto}'/>" alt="" loading="lazy"></c:if></span><span>Automaticky</span></label>
          <c:if test="${not empty discoYt}">
            <c:forEach var="n" items="maxresdefault,maxres1,maxres2,maxres3">
              <c:set var="ytSrc" value="/yt-thumb/${discoYt}/${n}.jpg"/>
              <label class="disco-src-tile"><input type="radio" name="src" value="${ytSrc}" ${discoImage == ytSrc ? 'checked' : ''}>
                <span class="disco-src-img"><img src="${ytSrc}" alt="" loading="lazy" onerror="this.closest('label').hidden=true"></span>
                <span>${n == 'maxresdefault' ? 'Titulní z YouTube' : 'Snímek z klipu '.concat(n.substring(6))}</span></label>
            </c:forEach>
          </c:if>
          <c:if test="${not empty discoImage and discoImage.startsWith('/uploads/')}">
            <label class="disco-src-tile"><input type="radio" name="src" value="<c:out value='${discoImage}'/>" checked>
              <span class="disco-src-img"><img src="<c:out value='${discoImage}'/>" alt="" loading="lazy"></span><span>Vlastní obrázek</span></label>
          </c:if>
        </div>
        <button type="submit" class="nd-btn main">Použít vybraný</button>
      </form>
      <form method="post" action="/admin/songs/preview" enctype="multipart/form-data" class="admin-inline-form disco-upload">
        <input type="hidden" name="csrf" value="${csrf}">
        <input type="hidden" name="song_id" value="${song.id}">
        <input type="hidden" name="target" value="disco">
        <input type="hidden" name="redirect" value="/admin/song?id=${song.id}">
        <label>Nebo nahraj vlastní fotku či snímek z videa <input type="file" name="file" accept="image/*" required></label>
        <button type="submit" class="nd-btn">Nahrát</button>
      </form>
    </section>

    <section class="admin-card song-card" id="img-places">
      <h3>Doladění pro každé místo</h3>
      <p class="am-note">Obrázek posuň myší nebo prstem, kolečkem nebo posuvníkem ho zvětšíš. Každé místo se ukládá zvlášť.</p>
      <div class="img-place-tabs" id="imgPlaceTabs" role="group" aria-label="Místo na webu">
        <button type="button" class="on" data-place="hudba" aria-pressed="true">Hudba <small>karta + ikonka v Karaoke</small></button>
        <button type="button" data-place="texty" aria-pressed="false">Texty <small>řádek v seznamu</small></button>
      </div>
      <div class="img-place" data-place="hudba">
      <c:if test="${empty discoShown}"><p class="text-dim">Píseň nemá klip ani obrázek. Nahraj ho nahoře.</p></c:if>
      <c:if test="${not empty discoShown}">
      <div class="disco-edit-wrap">
        <div class="disco-edit" id="discoEditor" style="--thumb-bg: url(&quot;<c:out value='${discoShown}'/>&quot;)" data-x="${song.posterX != null ? song.posterX : ''}" data-y="${song.posterY != null ? song.posterY : ''}" data-zoom="${song.posterZoom != null ? song.posterZoom : ''}">
          <img class="placed" src="<c:out value='${discoShown}'/>" alt="" draggable="false">
          <span class="disco-edit-name"><c:out value="${songTitle.title}"/></span>
        </div>
        <div class="kar-icon-prev">
          <c:choose>
            <c:when test="${not empty discoImage}"><span class="kar-icon"><img class="placed" id="karIcon" src="<c:out value='${discoShown}'/>" alt=""></span>
              <span class="text-dim">Ikonka v Karaoke: stejný posun jako karta</span></c:when>
            <c:otherwise><span class="text-dim">Ikonka v Karaoke: náhled klipu, dokud nevybereš hlavní obrázek.</span></c:otherwise>
          </c:choose>
        </div>
        <div>
          <div class="art-controls">
            <label class="art-zoom">Velikost
              <input type="range" id="posterZoom" min="40" max="300" step="1" value="100">
              <output id="posterZoomOut">100 %</output>
            </label>
            <button type="button" id="posterCenter" class="nd-btn">Na střed</button>
          </div>
          <form method="post" action="/admin/song" class="admin-inline-form art-form">
            <input type="hidden" name="csrf" value="${csrf}">
            <input type="hidden" name="id" value="${song.id}">
            <input type="hidden" name="action" value="save_poster">
            <input type="hidden" name="poster_x" id="posterX">
            <input type="hidden" name="poster_y" id="posterY">
            <input type="hidden" name="poster_zoom" id="posterZoomVal">
            <button type="submit" class="nd-btn main">Uložit posun</button>
            <button type="submit" name="auto" value="1" class="nd-btn">Bez posunu</button>
            <span class="text-dim">${song.posterZoom != null ? 'Teď: posunuto ručně' : 'Teď: střed obrázku'}</span>
          </form>
        </div>
      </div>
      </c:if>
      </div>
      <div class="img-place" data-place="texty" id="row-art" hidden>
      <c:choose>
        <c:when test="${empty rowArt}">
          <p class="text-dim">Píseň nemá klip ani obrázek, v seznamu má jen zlatou záři. Nahraj obrázek nahoře a pak ho tu posuneš.</p>
        </c:when>
        <c:otherwise>
          <p class="text-dim">
            Nahoře je řádek na počítači, pod ním na telefonu.
          </p>
          <div class="art-editor" id="artEditor"
               data-x="${song.artX != null ? song.artX : ''}" data-y="${song.artY != null ? song.artY : ''}" data-zoom="${song.artZoom != null ? song.artZoom : ''}">
            <c:forEach var="device" items="desk,phone">
              <div class="art-preview art-${device}">
                <span class="art-device">${device == 'desk' ? 'Počítač' : 'Telefon'}</span>
                <div class="song-row art-row">
                  <span class="song-row-art"><img src="<c:out value='${rowArt}'/>" alt="" draggable="false" data-trim-bars></span>
                  <span class="song-row-text">
                    <span class="song-row-title"><c:out value="${songTitle.title}"/></span>
                    <c:if test="${not empty songTitle.credits}"><span class="song-row-meta"><c:out value="${songTitle.credits}"/></span></c:if>
                  </span>
                </div>
              </div>
            </c:forEach>
          </div>
          <div class="art-controls">
            <label class="art-zoom">Velikost
              <input type="range" id="artZoom" min="25" max="300" step="1" value="100">
              <output id="artZoomOut">100 %</output>
            </label>
            <button type="button" id="artWhole" class="nd-btn">Celá fotka</button>
            <button type="button" id="artFill" class="nd-btn">Vyplnit řádek</button>
          </div>
          <form method="post" action="/admin/song" class="admin-inline-form art-form" id="artForm">
            <input type="hidden" name="csrf" value="${csrf}">
            <input type="hidden" name="id" value="${song.id}">
            <input type="hidden" name="action" value="save_art">
            <input type="hidden" name="art_x" id="artX">
            <input type="hidden" name="art_y" id="artY">
            <input type="hidden" name="art_zoom" id="artZoomVal">
            <button type="submit" class="nd-btn main">Uložit posun</button>
            <button type="submit" name="auto" value="1" class="nd-btn">Vrátit automaticky</button>
            <span class="text-dim">${song.artZoom != null ? 'Teď: nastaveno ručně' : 'Teď: automaticky'}</span>
          </form>
        </c:otherwise>
      </c:choose>
      </div>
      <script>
      // přepínač Hudba / Texty; #row-art nebo hláška o uložení řádku otevře rovnou Texty
      (function () {
        var box = document.getElementById('imgPlaceTabs');
        function pick(name) {
          box.querySelectorAll('[data-place]').forEach(function (b) { var on = b.dataset.place === name; b.classList.toggle('on', on); b.setAttribute('aria-pressed', on); });
          document.querySelectorAll('.img-place').forEach(function (p) { p.hidden = p.dataset.place !== name; });
          window.dispatchEvent(new Event('resize'));   // editory si přeměří velikost
        }
        box.addEventListener('click', function (e) { var b = e.target.closest('[data-place]'); if (b) pick(b.dataset.place); });
        var msg = new URLSearchParams(location.search).get('msg');
        if (location.hash === '#row-art' || msg === 'art_saved' || msg === 'bad_art') pick('texty');
      })();
      </script>
    </section>

    <section class="admin-card song-card" id="share-art">
      <h3>Obrázek pro sdílení odkazu</h3>
      <p class="am-note">Ukáže se, když někdo pošle odkaz na píseň (Facebook, WhatsApp), a u písně bez videa. Na šířku 16:9, nejvýš 20&nbsp;MB.</p>
      <div class="song-preview-toolbar">
        <label class="song-preview-upload">
          <input id="song-preview-input" type="file" accept="image/jpeg,image/png,image/webp" aria-label="Vybrat obrázek pro sdílení">
        </label>
        <c:if test="${not empty song.previewImageUrl}">
          <form method="post" action="/admin/songs/preview" class="song-preview-form" id="song-preview-delete">
            <input type="hidden" name="csrf" value="${csrf}">
            <input type="hidden" name="song_id" value="${song.id}">
            <input type="hidden" name="action" value="delete">
            <input type="hidden" name="redirect" value="/admin/song?uuid=${song.uuid}">
            <button type="submit" class="nd-btn del" onclick="return confirm('Smazat náhled?')">Smazat náhled</button>
          </form>
        </c:if>
      </div>

      <p id="song-preview-empty" class="text-dim"<c:if test="${not empty song.previewImageUrl}"> hidden</c:if>>Zatím žádný, vyber soubor.</p>

      <div id="song-cropper-wrap" class="song-cropper-wrap"<c:if test="${empty song.previewImageUrl}"> hidden</c:if>>
        <c:choose>
          <c:when test="${not empty song.previewImageUrl}">
            <img id="song-cropper-img" alt="Ořez náhledu" src="<c:out value='${song.previewImageUrl}'/>">
          </c:when>
          <c:otherwise>
            <img id="song-cropper-img" alt="Ořez náhledu">
          </c:otherwise>
        </c:choose>
        <div class="song-cropper-btns">
          <button type="button" id="song-zoom-out" class="am-ib" title="Oddálit" aria-label="Oddálit"><i class="fa-solid fa-magnifying-glass-minus"></i></button>
          <button type="button" id="song-zoom-in" class="am-ib" title="Přiblížit" aria-label="Přiblížit"><i class="fa-solid fa-magnifying-glass-plus"></i></button>
          <button type="button" id="song-rotate-left" class="am-ib" title="Otočit vlevo" aria-label="Otočit vlevo"><i class="fa-solid fa-rotate-left"></i></button>
          <button type="button" id="song-rotate-right" class="am-ib" title="Otočit vpravo" aria-label="Otočit vpravo"><i class="fa-solid fa-rotate-right"></i></button>
          <button type="button" id="song-crop-reset" class="nd-btn" title="Obnovit uložený">Obnovit</button>
          <button type="button" id="song-crop-save" class="nd-btn main">Uložit náhled</button>
        </div>
        <p id="song-crop-status" class="text-dim" hidden></p>
      </div>

      <form id="song-preview-form" method="post" action="/admin/songs/preview" enctype="multipart/form-data" hidden>
        <input type="hidden" name="csrf" value="${csrf}">
        <input type="hidden" name="song_id" value="${song.id}">
        <input type="hidden" name="redirect" value="/admin/song?uuid=${song.uuid}">
      </form>
    </section>
  </div>

  <%-- ===== Videa ===== --%>
  <div class="song-tab-panel" id="videa" role="tabpanel" hidden>
    <div class="am-list song-list">
      <c:if test="${empty videos}"><p class="am-none">Píseň zatím nemá žádné video.</p></c:if>
      <c:forEach var="v" items="${videos}">
      <article class="am-row am-row-two">
        <span class="am-thumb"><i class="fa-solid fa-music" aria-hidden="true"></i><img src="/yt-thumb/<c:out value='${v.youtubeId}'/>/mqdefault.jpg" alt="" loading="lazy"></span>
        <a class="am-main" href="https://www.youtube.com/watch?v=<c:out value='${v.youtubeId}'/>" target="_blank" rel="noopener"><b><c:out value="${v.title}"/></b><small>Přehrát na YouTube ↗</small></a>
        <span class="am-act">
          <form method="post" action="/admin/song">
          <input type="hidden" name="csrf" value="${csrf}">
          <input type="hidden" name="id" value="${song.id}">
          <input type="hidden" name="action" value="unlink_video">
            <input type="hidden" name="youtube_id" value="<c:out value='${v.youtubeId}'/>">
            <button type="submit" class="nd-btn" onclick="return confirm('Odpojit video od této písně? Na webu zůstane jako video bez písně.')">Odpojit</button>
          </form>
          <form method="post" action="/admin/song">
          <input type="hidden" name="csrf" value="${csrf}">
          <input type="hidden" name="id" value="${song.id}">
          <input type="hidden" name="action" value="delete_video">
            <input type="hidden" name="youtube_id" value="<c:out value='${v.youtubeId}'/>">
            <button type="submit" class="am-ib del" title="Smazat video" aria-label="Smazat video" onclick="return confirm('Smazat tohle video z celého webu? Synchronizace z YouTube ho už nevrátí.')"><i class="fa-solid fa-trash" aria-hidden="true"></i></button>
          </form>
        </span>
      </article>
      </c:forEach>
    </div>
    <section class="admin-card am-form">
      <h3>Přidat video k písni</h3>
      <form method="post" action="/admin/song" class="admin-form">
          <input type="hidden" name="csrf" value="${csrf}">
          <input type="hidden" name="id" value="${song.id}">
          <input type="hidden" name="action" value="link_video">
        <label>Odkaz na YouTube
          <input name="youtube_id" required placeholder="https://youtu.be/…" autocomplete="off">
        </label>
        <label>Název <small>nepovinné, jinak zůstane ten z YouTube</small>
          <input name="title" autocomplete="off">
        </label>
        <div class="am-formend"><button type="submit" class="nd-btn main">Přidat video</button></div>
      </form>
    </section>
  </div>

  <%-- ===== Karaoke: stav časů u každého videa písně, ladění je na /admin/karaoke?yt=… ===== --%>
  <div class="song-tab-panel" id="karaoke" role="tabpanel" hidden>
    <c:choose>
      <c:when test="${empty karaoke}">
        <p class="am-none">Karaoke tahle píseň zatím nemá. Potřebuje video a český text.</p>
        <div class="am-formend">
          <c:if test="${empty videos}"><a class="nd-btn" href="#videa">Přidat video</a></c:if>
          <c:if test="${empty locales['cs'].words}"><a class="nd-btn" href="#texty">Doplnit český text</a></c:if>
        </div>
      </c:when>
      <c:otherwise>
        <p class="am-note">Časy řádků se počítají samy. Když některý nesedí, doladíš ho ručně a tvoje úprava má vždy přednost.</p>
        <div class="am-list song-list">
          <c:forEach var="k" items="${karaoke}">
          <article class="am-row">
            <span class="am-thumb"><i class="fa-solid fa-microphone" aria-hidden="true"></i><img src="/yt-thumb/<c:out value='${k.youtubeId}'/>/mqdefault.jpg" alt="" loading="lazy"></span>
            <a class="am-main" href="/admin/karaoke?yt=<c:out value='${k.youtubeId}'/>"><b><c:out value="${k.title}"/></b><small>Doladit časy řádků</small>
              <span class="am-tags"><span class="am-tag${k.manual ? ' ok' : k.auto ? '' : ' miss'}">${k.manual ? 'časy doladěné' : k.auto ? 'časy automaticky' : 'časy chybí'}</span></span></a>
            <span class="am-act"><i class="fa-solid fa-pen" aria-hidden="true"></i></span>
          </article>
          </c:forEach>
        </div>
      </c:otherwise>
    </c:choose>
  </div>

  <%-- ===== Premiéra: datum a čas, kdy píseň nebo video vyjde – na webu odpočet (úvod, stránka písně) ===== --%>
  <div class="song-tab-panel" id="premiere" role="tabpanel" hidden>
    <section class="admin-card am-form">
      <h3>Kdy to vyjde</h3>
      <c:if test="${not empty premiere}"><p class="song-state"><span class="am-tag ok">${premiere.out ? 'vyšlo' : 'naplánováno'}</span> <b>${premiere.when}</b> · ${premiere.kind == 'song' ? 'nový song' : 'nové video'}</p></c:if>
      <p class="am-note">Na úvodu i u písně poběží odpočet, po premiéře se 24&nbsp;hodin ukazuje „Venku!“. Čas je pražský.</p>
      <form method="post" action="/admin/song" class="admin-form">
          <input type="hidden" name="csrf" value="${csrf}">
          <input type="hidden" name="id" value="${song.id}">
          <input type="hidden" name="action" value="save_release">
        <div class="song-half">
          <label>Datum a čas
            <input type="datetime-local" name="release_at" value="${empty premiere ? '' : premiere.localInput}" required>
          </label>
          <label>Co vychází
            <select name="release_kind">
              <option value="clip" ${(empty premiere and not empty videos) or premiere.kind == 'clip' ? 'selected' : ''}>Nové video</option>
              <option value="song" ${(empty premiere and empty videos) or premiere.kind == 'song' ? 'selected' : ''}>Nový song (zatím bez videa)</option>
            </select>
          </label>
        </div>
        <div class="am-formend"><button type="submit" class="nd-btn main">Uložit premiéru</button></div>
      </form>
    </section>

    <%-- Neveřejné video z YouTube: do premiéry je uložené jen tady (songs.premiere_video_id), žádná veřejná stránka ani API ho nevidí.
         V čas premiéry ho server sám přidá k písni (job/PremiereJob). Jinde (Přidat track, ruční formulář) ho před premiérou nepřidávej –
         web by ho stejně odmítl. --%>
    <section class="admin-card am-form">
      <h3>Video k premiéře</h3>
      <p class="am-note">Na YouTube ho nahraj jako <b>Neveřejné</b> a zapni <b>Povolit vkládání</b>. Do premiéry ho uvidíš jen tady, pak se samo objeví u písně, v Hudbě i v Novinkách.</p>
      <form method="post" action="/admin/song" class="admin-form">
          <input type="hidden" name="csrf" value="${csrf}">
          <input type="hidden" name="id" value="${song.id}">
          <input type="hidden" name="action" value="premiere_video">
        <label>Odkaz na YouTube <small>prázdné pole video odebere</small>
          <input type="text" name="youtube" value="<c:out value='${premiereVideo}'/>" placeholder="https://youtu.be/…" autocomplete="off">
        </label>
        <div class="am-formend"><button type="submit" class="nd-btn main">Uložit video</button></div>
      </form>
      <c:if test="${not empty premiereVideo}">
        <p class="song-state"><i class="fa-solid fa-lock" aria-hidden="true"></i> Čeká na premiéru, vidíš ho jen ty:</p>
        <div class="premiere-preview"><iframe src="https://www.youtube-nocookie.com/embed/<c:out value='${premiereVideo}'/>" title="Náhled videa k premiéře" allow="encrypted-media; picture-in-picture; fullscreen" loading="lazy"></iframe></div>
      </c:if>
    </section>

    <c:if test="${not empty premiere}">
    <%-- NOUZOVÉ VYPÍNAČE kinosálu (service/PremiereLive, app_settings premiere_off_*): platí pro všechny diváky do pár
         vteřin; odpočet, sál a klip běží vždy dál. Nouzový režim = vypnout všechno najednou. --%>
    <section class="admin-card am-form" id="premiere-vypinace">
      <h3>Nouzové vypínače sálu</h3>
      <p class="am-note">Když se něco pokazí nebo je chat zahlcený. Platí pro všechny diváky do pár vteřin. Odpočet, sál a video běží vždy dál.</p>
      <c:forEach var="sw" items="${premiereOff}">
        <form method="post" action="/admin/song" class="song-switch">
          <input type="hidden" name="csrf" value="${csrf}">
          <input type="hidden" name="id" value="${song.id}">
          <input type="hidden" name="action" value="premiere_switch">
          <input type="hidden" name="co" value="${sw.key}">
          <input type="hidden" name="vyp" value="${sw.value ? '0' : '1'}">
          <span>${sw.key == 'chat' ? 'Chat' : sw.key == 'reakce' ? 'Smajlíci a vlna' : sw.key == 'efekty' ? 'Efekty (vlna, létání)' : 'Kvíz'}</span>
          <span class="am-tag${sw.value ? ' miss' : ' ok'}">${sw.value ? 'vypnuto' : 'zapnuto'}</span>
          <button type="submit" class="nd-btn">${sw.value ? 'Zapnout' : 'Vypnout'}</button>
        </form>
      </c:forEach>
      <form method="post" action="/admin/song" class="am-formend song-foot">
          <input type="hidden" name="csrf" value="${csrf}">
          <input type="hidden" name="id" value="${song.id}">
          <input type="hidden" name="action" value="premiere_switch">
        <input type="hidden" name="co" value="vse">
        <button type="submit" name="vyp" value="1" class="nd-btn del"><i class="fa-solid fa-triangle-exclamation" aria-hidden="true"></i> Vypnout všechno</button>
        <button type="submit" name="vyp" value="0" class="nd-btn">Zapnout všechno</button>
      </form>
    </section>
    <section class="admin-card am-form admin-danger">
      <h3>Zrušit premiéru</h3>
      <p class="am-note">Odpočet zmizí z webu. Píseň ani video se nesmažou.</p>
      <form method="post" action="/admin/song">
          <input type="hidden" name="csrf" value="${csrf}">
          <input type="hidden" name="id" value="${song.id}">
          <input type="hidden" name="action" value="clear_release">
          <button type="submit" class="nd-btn del" onclick="return confirm('Zrušit premiéru?')"><i class="fa-solid fa-xmark" aria-hidden="true"></i> Zrušit premiéru</button>
      </form>
    </section>
    </c:if>
  </div>
</main>
<script>
// Záložky písně: Základ · Texty · Obrázky · Videa · Karaoke · Premiéra. Která je otevřená, říká adresa (#texty); odkaz na prvek
// uvnitř záložky (#lyric-help, #row-art…) otevře jeho záložku. Po uložení vrací server hlášku (msg), podle ní
// se otevře záložka, ve které se pracovalo.
(function () {
  var tabs = document.querySelectorAll('.song-tabs [data-tab]');
  if (!tabs.length) return;
  var byMsg = { video_linked: 'videa', video_unlinked: 'videa', video_deleted: 'videa', bad_youtube: 'videa',
    text_deleted: 'texty', locale_saved: 'texty', bad_seo_slug: 'texty', seo_slug_taken: 'texty', translated: 'texty',
    no_translator: 'texty', no_cs_source: 'texty', translate_failed: 'texty', help_saved: 'texty', help_deleted: 'texty',
    release_saved: 'premiere', release_cleared: 'premiere', bad_release: 'premiere', switch_saved: 'premiere',
    premiere_video_saved: 'premiere', premiere_video_cleared: 'premiere',
    art_saved: 'obrazky', poster_saved: 'obrazky', bad_art: 'obrazky', disco_saved: 'obrazky', preview_saved: 'obrazky',
    preview_deleted: 'obrazky', too_large: 'obrazky', invalid_image: 'obrazky', no_file: 'obrazky' };
  function show(name, push) {
    if (!document.getElementById(name)) name = 'zaklad';
    document.querySelectorAll('.song-tab-panel').forEach(function (p) { p.hidden = p.id !== name; });
    tabs.forEach(function (t) {
      var on = t.dataset.tab === name;
      t.classList.toggle('on', on);
      t.setAttribute('aria-selected', on ? 'true' : 'false');
      // na telefonu je řádek záložek delší než displej: vybraná se posune do záběru (jen do strany, stránka neskočí)
      if (on) t.parentNode.scrollLeft = t.offsetLeft - (t.parentNode.clientWidth - t.offsetWidth) / 2;
    });
    if (push) history.replaceState(null, '', location.pathname + location.search + '#' + name);
    // editory obrázků si při zobrazení přeměří velikost
    window.dispatchEvent(new Event('resize'));
  }
  function fromAddress() {
    var hash = decodeURIComponent(location.hash.slice(1));
    var el = hash && document.getElementById(hash);
    if (el && el.classList.contains('song-tab-panel')) return hash;
    if (el) { var p = el.closest('.song-tab-panel'); if (p) return p.id; }
    var q = new URLSearchParams(location.search);
    if (byMsg[q.get('msg')]) return byMsg[q.get('msg')];
    if (q.get('tab')) return 'texty';
    return 'zaklad';
  }
  tabs.forEach(function (t) { t.addEventListener('click', function () { show(t.dataset.tab, true); }); });
  document.querySelectorAll('a[href^="#"]').forEach(function (a) {
    a.addEventListener('click', function () { setTimeout(function () { show(fromAddress(), false); }, 0); });
  });
  addEventListener('hashchange', function () { show(fromAddress(), false); });
  // skrytá výzva o pomoc s textem se otevře, když na ni vede odkaz
  if (location.hash === '#lyric-help') document.getElementById('lyric-help').open = true;
  show(fromAddress(), false);
  var target = location.hash && document.getElementById(decodeURIComponent(location.hash.slice(1)));
  if (target && !target.classList.contains('song-tab-panel')) target.scrollIntoView();
})();
</script>

<script>
// Rozepsané a neuložené: každý formulář se ukládá zvlášť, takže uložení jednoho (nebo odchod ze stránky) by zahodilo
// změny v ostatních. Zeptáme se dřív, než se ztratí.
(function () {
  var page = document.querySelector('.admin-song-page'), dirty = [], leaving = false;
  function mark(e) { var f = e.target.form; if (f && dirty.indexOf(f) < 0) dirty.push(f); }
  page.addEventListener('input', mark);
  page.addEventListener('change', mark);
  // až po vlastním dotazu formuláře („Opravdu smazat?“): zrušené odeslání se nepočítá
  document.addEventListener('submit', function (e) {
    if (e.defaultPrevented || !page.contains(e.target)) return;
    var others = dirty.filter(function (f) { return f !== e.target; });
    if (others.length && !confirm('Jinde na stránce máš neuložené změny a tímhle o ně přijdeš. Pokračovat?')) { e.preventDefault(); return; }
    leaving = true;
  });
  addEventListener('beforeunload', function (e) { if (dirty.length && !leaving) { e.preventDefault(); e.returnValue = ''; } });
})();
</script>
<link href="/vendor/cropper/cropper.min.css" rel="stylesheet">
<script src="/vendor/cropper/cropper.min.js"></script>
<script>
(function () {
  function wireCopy(btnId, sourceId, copiedId) {
    const copyBtn = document.getElementById(btnId);
    const sourceEl = document.getElementById(sourceId);
    const copiedEl = document.getElementById(copiedId);
    if (!copyBtn || !sourceEl) return;
    copyBtn.addEventListener('click', function () {
      const text = sourceEl.textContent.trim();
      const done = function () {
        if (!copiedEl) return;
        copiedEl.hidden = false;
        setTimeout(function () { copiedEl.hidden = true; }, 1200);
      };
      if (navigator.clipboard && navigator.clipboard.writeText) {
        navigator.clipboard.writeText(text).then(done).catch(function () {
          window.prompt('Zkopíruj:', text);
        });
      } else {
        window.prompt('Zkopíruj:', text);
      }
    });
  }
  wireCopy('song-uuid-copy', 'song-uuid', 'song-uuid-copied');
  wireCopy('song-share-copy', 'song-share-url', 'song-share-copied');

  document.querySelectorAll('.locale-tab').forEach(function (btn) {
    btn.addEventListener('click', function () {
      var lang = btn.getAttribute('data-lang');
      document.querySelectorAll('.locale-tab').forEach(function (b) { b.classList.toggle('on', b === btn); b.setAttribute('aria-pressed', b === btn); });
      document.querySelectorAll('.locale-panel').forEach(function (p) {
        p.classList.toggle('hidden', p.getAttribute('data-panel') !== lang);
      });
    });
  });
})();
</script>
<script>
(function () {
  const input = document.getElementById('song-preview-input');
  const wrap = document.getElementById('song-cropper-wrap');
  const img = document.getElementById('song-cropper-img');
  const form = document.getElementById('song-preview-form');
  const empty = document.getElementById('song-preview-empty');
  const statusEl = document.getElementById('song-crop-status');
  const csrf = form.querySelector('input[name="csrf"]').value;
  let cropper = null;
  let objectUrl = null;
  let lastSavedUrl = (img.getAttribute('src') || '').trim() || null;

  const cropperOpts = {
    aspectRatio: 16 / 9,
    viewMode: 1,
    dragMode: 'move',
    autoCropArea: 1,
    movable: true,
    rotatable: true,
    scalable: true,
    zoomOnWheel: true,
    background: false,
    responsive: true
  };

  function setStatus(msg) {
    if (!statusEl) return;
    if (!msg) { statusEl.hidden = true; statusEl.textContent = ''; return; }
    statusEl.hidden = false;
    statusEl.textContent = msg;
  }

  function showEditor(hasImage) {
    wrap.hidden = !hasImage;
    if (empty) empty.hidden = hasImage;
  }

  function initCropper() {
    if (cropper) { cropper.destroy(); cropper = null; }
    cropper = new Cropper(img, cropperOpts);
  }

  function loadUrl(url) {
    if (!url) {
      if (cropper) { cropper.destroy(); cropper = null; }
      if (objectUrl) { URL.revokeObjectURL(objectUrl); objectUrl = null; }
      img.removeAttribute('src');
      showEditor(false);
      setStatus('');
      return;
    }
    showEditor(true);
    if (cropper) { cropper.destroy(); cropper = null; }
    const onReady = function () {
      img.removeEventListener('load', onReady);
      img.removeEventListener('error', onReady);
      if (img.naturalWidth) initCropper();
    };
    img.addEventListener('load', onReady);
    img.addEventListener('error', onReady);
    img.src = url;
    if (img.complete && img.naturalWidth) onReady();
  }

  function loadFile(f) {
    if (!f) return;
    if (f.size > 20 * 1024 * 1024) { alert('Soubor je příliš velký (max. 20 MB).'); return; }
    if (objectUrl) URL.revokeObjectURL(objectUrl);
    objectUrl = URL.createObjectURL(f);
    loadUrl(objectUrl);
  }

  input.addEventListener('change', function () {
    loadFile(this.files && this.files[0]);
  });

  document.getElementById('song-crop-reset').addEventListener('click', function () {
    input.value = '';
    if (objectUrl) { URL.revokeObjectURL(objectUrl); objectUrl = null; }
    if (lastSavedUrl) loadUrl(lastSavedUrl);
    else loadUrl(null);
  });
  document.getElementById('song-zoom-in').addEventListener('click', function () { if (cropper) cropper.zoom(0.1); });
  document.getElementById('song-zoom-out').addEventListener('click', function () { if (cropper) cropper.zoom(-0.1); });
  document.getElementById('song-rotate-left').addEventListener('click', function () { if (cropper) cropper.rotate(-90); });
  document.getElementById('song-rotate-right').addEventListener('click', function () { if (cropper) cropper.rotate(90); });

  document.getElementById('song-crop-save').addEventListener('click', function () {
    if (!cropper) return;
    const canvas = cropper.getCroppedCanvas({
      width: 1280,
      height: 720,
      imageSmoothingQuality: 'high',
      fillColor: '#000'
    });
    if (!canvas) return;
    setStatus('Ukládám…');
    canvas.toBlob(async function (blob) {
      if (!blob) { setStatus('Nepodařilo se vytvořit obrázek.'); return; }
      const fd = new FormData(form);
      fd.append('preview', blob, 'preview.jpg');
      try {
        const res = await fetch(form.action, {
          method: 'POST',
          body: fd,
          headers: {
            'Accept': 'application/json',
            'X-Requested-With': 'XMLHttpRequest',
            'X-CSRF-Token': csrf
          },
          credentials: 'same-origin'
        });
        const data = await res.json().catch(function () { return null; });
        if (!res.ok || !data || !data.ok) {
          const err = data && data.error;
          if (err === 'csrf') alert('Relace vypršela — obnov stránku a zkus znovu.');
          else if (err === 'too_large') alert('Soubor je příliš velký.');
          else if (err === 'invalid_image') alert('Neplatný obrázek.');
          else alert('Uložení selhalo.');
          setStatus('');
          return;
        }
        lastSavedUrl = data.url;
        if (objectUrl) { URL.revokeObjectURL(objectUrl); objectUrl = null; }
        input.value = '';
        loadUrl(data.url);
        setStatus('Uloženo.');
        setTimeout(function () { setStatus(''); }, 2000);
      } catch (e) {
        alert('Síťová chyba při ukládání.');
        setStatus('');
      }
    }, 'image/jpeg', 0.9);
  });

  // Always open editor when a preview already exists
  if (lastSavedUrl) {
    if (img.complete && img.naturalWidth) initCropper();
    else img.addEventListener('load', function once() {
      img.removeEventListener('load', once);
      initCropper();
    });
  }
})();
</script>
<script>
// Hlavní obrázek na kartě na Hudbě (a v ikonce Karaoke): obrázek táhneš myší / prstem, kolečkem nebo posuvníkem zvětšíš. Stejné CSS proměnné jako
// karta na Hudbě (--px / --py = bod obrázku v procentech, který je vidět uprostřed; --pz = zvětšení).
(function () {
  var ed = document.getElementById('discoEditor');
  if (!ed) return;
  var img = ed.querySelector('img'), range = document.getElementById('posterZoom'), out = document.getElementById('posterZoomOut');
  var num = function (v, d) { v = parseFloat(v); return isFinite(v) ? v : d; };
  var clamp = function (v, a, b) { return Math.max(a, Math.min(b, v)); };
  var st = { x: num(ed.dataset.x, 50), y: num(ed.dataset.y, 50), z: num(ed.dataset.zoom, 1) };
  function apply() {
    st.z = clamp(st.z, 0.4, 3); st.x = clamp(st.x, 0, 100); st.y = clamp(st.y, 0, 100);
    [img, document.getElementById('karIcon')].forEach(function (i) {   // karta na Hudbě i ikonka v Karaoke mají stejný posun
      if (i) { i.style.setProperty('--px', st.x.toFixed(2)); i.style.setProperty('--py', st.y.toFixed(2)); i.style.setProperty('--pz', st.z.toFixed(3)); }
    });
    range.value = Math.round(st.z * 100); out.textContent = Math.round(st.z * 100) + ' %';
    document.getElementById('posterX').value = st.x.toFixed(2);
    document.getElementById('posterY').value = st.y.toFixed(2);
    document.getElementById('posterZoomVal').value = st.z.toFixed(2);
  }
  var drag = null;
  // O kolik pixelů se obrázek posune, když se --px (nebo --py) změní o 1: posun uvnitř karty (object-position, jen ve
  // směru, kde obrázek přečuhuje) a posun celého zvětšeného / zmenšeného obrázku (scale kolem stejného bodu).
  // Díky tomu obrázek jede pod prstem stejným směrem při zvětšení i zmenšení.
  function step(size, natural, otherSize, otherNatural) {
    var cover = Math.max(size / natural, otherSize / otherNatural), over = natural * cover - size;
    return ((1 - st.z) * size - st.z * over) / 100;
  }
  ed.addEventListener('pointerdown', function (e) {
    var r = ed.getBoundingClientRect(), nw = img.naturalWidth || r.width, nh = img.naturalHeight || r.height;
    drag = { px: e.clientX, py: e.clientY, x: st.x, y: st.y, kx: step(r.width, nw, r.height, nh), ky: step(r.height, nh, r.width, nw) };
    ed.setPointerCapture(e.pointerId); e.preventDefault();
  });
  ed.addEventListener('pointermove', function (e) {
    if (!drag) return;
    if (Math.abs(drag.kx) > 0.02) st.x = drag.x + (e.clientX - drag.px) / drag.kx;
    if (Math.abs(drag.ky) > 0.02) st.y = drag.y + (e.clientY - drag.py) / drag.ky;
    apply();
  });
  var end = function () { drag = null; };
  ed.addEventListener('pointerup', end); ed.addEventListener('pointercancel', end);
  ed.addEventListener('wheel', function (e) { e.preventDefault(); st.z *= e.deltaY < 0 ? 1.06 : 1 / 1.06; apply(); }, { passive: false });
  range.addEventListener('input', function () { st.z = range.value / 100; apply(); });
  document.getElementById('posterCenter').addEventListener('click', function () { st.x = 50; st.y = 50; apply(); });
  apply();
})();
</script>
<script src="/js/trim-bars.js?v=<%= assetVersion %>"></script>
<script>
// the picture in the song's Texty row: drag to move it, wheel / slider to resize. The same CSS
// variables as on the Texty page (--tx = moved sideways, in % of the picture area, --py = the point
// of the picture, in % of its height, on the area's 45 % line, --az = size compared with "as wide as
// the area"), so the preview is exactly what visitors see, on a computer and on a phone.
(function () {
  var ed = document.getElementById('artEditor');
  if (!ed) return;
  var rows = [].slice.call(ed.querySelectorAll('.art-row'));
  var imgs = [].slice.call(ed.querySelectorAll('.song-row-art img'));
  var range = document.getElementById('artZoom'), outEl = document.getElementById('artZoomOut');
  var num = function (s, d) { var v = parseFloat(s); return isFinite(v) ? v : d; };
  var clamp = function (v, a, b) { return Math.max(a, Math.min(b, v)); };
  var st = { x: num(ed.dataset.x, 0), y: num(ed.dataset.y, 45), z: num(ed.dataset.zoom, 1) };

  function apply() {
    st.x = clamp(st.x, -400, 400); st.y = clamp(st.y, -200, 300); st.z = clamp(st.z, 0.25, 3);
    imgs.forEach(function (i) {
      i.style.setProperty('--tx', st.x.toFixed(2));
      i.style.setProperty('--py', st.y.toFixed(2));
      i.style.setProperty('--az', st.z.toFixed(3));
      // moved by hand = the whole picture with its own soft edges, as on the Texty page
      i.toggleAttribute('data-manual', !(Math.abs(st.x) < 0.01 && Math.abs(st.y - 45) < 0.01 && Math.abs(st.z - 1) < 0.001));
    });
    range.value = Math.round(st.z * 100);
    outEl.textContent = Math.round(st.z * 100) + ' %';
    document.getElementById('artX').value = st.x.toFixed(2);
    document.getElementById('artY').value = st.y.toFixed(2);
    document.getElementById('artZoomVal').value = st.z.toFixed(2);
  }
  // the picture area of a row and the height of the whole picture at 100 % (as wide as the area)
  function sizes(row) {
    var box = row.querySelector('.song-row-art').getBoundingClientRect(), img = imgs[0];
    var nw = img.naturalWidth || 16, nh = img.naturalHeight || 9;
    return { bw: box.width, bh: box.height, h: box.width * nh / nw };
  }
  // resize around the middle of the area (the picture grows from its left edge, so shift it back)
  function zoomTo(z) {
    z = clamp(z, 0.25, 3);
    st.x = 50 - (50 - st.x) * z / st.z;
    st.z = z;
    apply();
  }

  rows.forEach(function (row) {
    var drag = null;
    row.addEventListener('pointerdown', function (e) {
      drag = { px: e.clientX, py: e.clientY, x: st.x, y: st.y, s: sizes(row) };
      row.setPointerCapture(e.pointerId);
      row.classList.add('dragging');
      e.preventDefault();
    });
    row.addEventListener('pointermove', function (e) {
      if (!drag) return;
      // the picture follows the pointer: sideways in % of the area, up / down in % of the picture
      st.x = drag.x + (e.clientX - drag.px) / drag.s.bw * 100;
      st.y = drag.y - (e.clientY - drag.py) / (drag.s.h * st.z) * 100;
      apply();
    });
    var end = function () { drag = null; row.classList.remove('dragging'); };
    row.addEventListener('pointerup', end);
    row.addEventListener('pointercancel', end);
    row.addEventListener('wheel', function (e) {
      e.preventDefault();
      zoomTo(st.z * (e.deltaY < 0 ? 1.06 : 1 / 1.06));
    }, { passive: false });
  });
  range.addEventListener('input', function () { zoomTo(range.value / 100); });
  // the whole picture at the right end of the computer row (the row fades out to the left)
  document.getElementById('artWhole').addEventListener('click', function () {
    var s = sizes(rows[0]);
    st.z = Math.min(1, s.bh / s.h);
    st.x = (1 - st.z) * 100;
    // its top at 45 % of the area minus py of the picture; put its middle in the area's middle
    st.y = (0.45 * s.bh - (s.bh - s.h * st.z) / 2) / (s.h * st.z) * 100;
    apply();
  });
  document.getElementById('artFill').addEventListener('click', function () { st.x = 0; st.y = 45; st.z = 1; apply(); });
  apply();
})();
</script>
<%@ include file="/includes/footer.jsp" %>
