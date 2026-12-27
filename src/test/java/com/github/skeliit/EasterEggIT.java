package com.github.skeliit;

import org.junit.jupiter.api.Test;
import org.openqa.selenium.By;
import org.openqa.selenium.Dimension;
import org.openqa.selenium.JavascriptExecutor;

import static org.junit.jupiter.api.Assertions.assertEquals;

/** Easter egg v patičce: nápis SKELO SQUAD a WELCOME se smí ukázat až po sedmém ťuknutí, ne při prvním. */
class EasterEggIT extends UiTestSupport {
    private static final String STAV = "var h=document.querySelector('.foot-squad');"
            + "return ['.sq-sign','.sq-unlock','.sq-lamp'].map(function(s){return getComputedStyle(h.querySelector(s)).visibility}).join(' ')";

    @Test
    void napisAzPoDoklikani() throws Exception {
        JavascriptExecutor js = (JavascriptExecutor) driver;
        for (String verze : new String[]{"harfa", "tunel"}) {
            driver.manage().window().setSize(new Dimension(1440, 900));
            driver.get(BASE_URL + "/cs/about?egg=" + verze);
            new org.openqa.selenium.support.ui.WebDriverWait(driver, java.time.Duration.ofSeconds(10)).until(d -> !d.findElements(By.cssSelector(".foot-squad .sq-str")).isEmpty());   // skript easter eggu už běží
            for (int i = 1; i <= 6; i++) {
                js.executeScript("document.querySelector('.foot-squad .sq-seal').click()");
                Thread.sleep(150);
                assertEquals("hidden hidden hidden", js.executeScript(STAV), verze + ": po " + i + ". ťuknutí nesmí být nic vidět");
            }
            js.executeScript("document.querySelector('.foot-squad .sq-seal').click()");
            boolean ok = false;
            for (int i = 0; i < 60 && !ok; i++) { Thread.sleep(250); ok = "visible visible visible".equals(js.executeScript(STAV)); }
            assertEquals(true, ok, verze + ": po doklikání se ukáže nápis, WELCOME i smajlíci");
        }
    }
}
