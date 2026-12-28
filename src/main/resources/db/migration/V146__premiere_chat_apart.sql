-- Chat z premiéry zvlášť od komentářů pod videem (Skeli 28. 12. 2026): 1 = zpráva napsaná v kinosále.
-- Pod videem se standardně ukazují jen běžné komentáře, zprávy z premiéry až po přepnutí na záznam.
ALTER TABLE `video_comments`
  ADD COLUMN `premiere` TINYINT(1) NOT NULL DEFAULT 0;

-- Už napsané zprávy: do chatu šlo psát nejdéle 6 hodin po začátku premiéry (PremiereLiveServlet.CHAT_AFTER_MS) a před
-- premiérou video nikde jinde nebylo. "updated_at = updated_at", aby se zprávy netvářily jako upravené.
UPDATE `video_comments` vc
  JOIN `songs` s ON BINARY s.premiere_video_id = BINARY vc.youtube_id
   SET vc.premiere = 1, vc.updated_at = vc.updated_at
 WHERE s.release_at IS NOT NULL AND vc.parent_id IS NULL
   AND vc.created_at <= FROM_UNIXTIME(s.release_at / 1000 + 6 * 3600);

-- zkušební sál (?song=sim)
UPDATE `video_comments` SET premiere = 1, updated_at = updated_at WHERE youtube_id = 'pmSimChat01';

-- odpověď patří tam, kde je zpráva, na kterou odpovídá
UPDATE `video_comments` r JOIN `video_comments` p ON p.id = r.parent_id
   SET r.premiere = 1, r.updated_at = r.updated_at
 WHERE p.premiere = 1;
