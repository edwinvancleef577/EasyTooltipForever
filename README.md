![EasyTooltip Forever](.github/social-preview.jpg)

# EasyTooltip for OctoWoW Forever

**0.2.0-alpha · Interface 16001 · VanCleef**

Keep the world unit tooltip beside your pointer. When you move off a unit, its text can follow the cursor while fading. EasyTooltip uses the game’s live tooltip and leaves item, spell and portrait tooltips in their usual places.

## Install

Close the client. Place this repository in `Interface/AddOns/easytooltip`. If you downloaded a GitHub ZIP, rename the extracted folder to `easytooltip`. Check for `Interface/AddOns/easytooltip/easytooltip.toc` and restart the game. EasyCore is included.

If you already use the original `EasyToolip` folder, update it in place to keep its character settings. Install only one copy.

## Set up

- Open **/ett** or click the minimap icon. Choose **At cursor** or **WoW default**. Automatic placement flips at screen edges. You can also choose a preferred corner.
- Slide X and Y from −50 to 250. Size ranges from 60% to 180%. The tooltip adjusts its height for wrapped lines, including quest objectives.
- Choose how long text stays visible, how quickly it fades and whether it follows the cursor during the fade. Set both times to zero for immediate dismissal. The fading copy contains readable text only. Live health, threat and spell indicators disappear when you leave a unit.
- **Defaults** restores automatic cursor placement, X 112, Y 0, size 70%, hold 0 ms, fade 250 ms, follow on and minimap icon on. Updating preserves saved settings.
- Try **/ett test** over empty ground. **/ett status** reports settings. **/ett icon** toggles the minimap icon. **/ett reset** resets window and icon positions. Choose a character profile with **/ett profile Name**, then use **/reload**.

EasyTooltip works independently. With EasyThreat Forever 0.5.0 and EasyCast Forever 0.3.15 it reserves space below the health bar for threat rows and spell hints. Enable those features in the respective add-ons. EasyCast yields tooltip placement to EasyTooltip while it is loaded.

## Deutsch

EasyTooltip zeigt den Einheitentooltip am Mauszeiger. Beim Verlassen einer Einheit kann der Text der Maus folgen und dabei verblassen. Gegenstände, Zauber und Porträts behalten ihre gewohnte Position.

Den Client beenden. Den entpackten Ordner in `easytooltip` umbenennen und direkt in `Interface/AddOns` legen. Danach das Spiel neu starten. Wer bereits den Ordner `EasyToolip` verwendet, aktualisiert diesen direkt und behält so die Einstellungen. Nur eine Kopie installieren. EasyCore ist enthalten.

- **/ett** oder das Minimap-Symbol öffnet die Einstellungen. Zwischen WoW-Standard und Mauszeiger wählen. Die automatische Position wechselt am Bildschirmrand die Seite. Alternativ eine bevorzugte Ecke wählen.
- Die Regler für X und Y reichen von −50 bis 250. Die Größe ist von 60 bis 180 % einstellbar. Bei Zeilenumbrüchen, etwa in Questzielen, passt sich die Höhe an.
- Verweildauer, Ausblendzeit und das Folgen beim Ausblenden sind getrennt einstellbar. Beide Zeiten auf null stellen, um sofort auszublenden. Beim Verlassen der Einheit verschwinden Lebensbalken, Bedrohung und Zaubersymbole. Nur der lesbare Text verblasst.
- **Standardwerte** stellt die automatische Position am Mauszeiger mit X 112, Y 0, Größe 70 %, Verweildauer 0 ms und Ausblendzeit 250 ms wieder her. Folgen und Minimap-Symbol sind aktiv. Gespeicherte Einstellungen bleiben beim Aktualisieren erhalten.
- **/ett test** zeigt eine Vorschau auf leerem Boden. **/ett status** zeigt die Einstellungen. **/ett icon** schaltet das Minimap-Symbol um. **/ett reset** setzt Fenster- und Symbolposition zurück. Mit **/ett profile Name** ein Profil wählen und mit **/reload** laden.

EasyTooltip funktioniert eigenständig. EasyThreat Forever 0.5.0 und EasyCast Forever 0.3.15 können unter dem Lebensbalken Bedrohung und Zauber anzeigen. Diese Anzeigen im jeweiligen Add-on aktivieren. EasyTooltip übernimmt die Positionierung von EasyCast.

## License

See [LICENSE](LICENSE).
