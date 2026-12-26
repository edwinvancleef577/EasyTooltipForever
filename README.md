![EasyTooltip Forever](.github/social-preview.jpg)

# EasyTooltip v1.12.1 for OctoWoW Forever

I built EasyTooltip mainly for my other two add-ons, [EasyCast](https://github.com/edwinvancleef577/EasyCastForever) and [EasyThreat](https://github.com/edwinvancleef577/EasyThreatForever). Hover an enemy to see your spell bindings and who has aggro in the same tooltip.

![An enemy tooltip with an EasyThreat aggro bar and EasyCast mouse bindings](docs/images/EasyTooltipForever_2.png)

EasyTooltip also works on its own. Choose what appears on unit frames, world units, spells and abilities, items, buffs and debuffs, and world objects. Preview each layout as you edit it.

**[Download EasyTooltip](https://github.com/edwinvancleef577/EasyTooltipForever/archive/refs/heads/main.zip)** · [Install](#install) · [Deutsch](#deutsch) · Interface 16001 · VanCleef

## Install

Close the client and extract the GitHub ZIP. For a new installation, rename the extracted folder to `EasyTooltipForever` and place it in `Interface/AddOns`. Check for `Interface/AddOns/EasyTooltipForever/EasyTooltipForever.toc`, then restart the game. EasyCore is included.

**Updating an existing installation?** Keep your current folder name, including `easytooltip` or `EasyToolip`, and update its contents in place. Each folder name has its own character settings. Install only one copy.

## Set up

Use the cogwheel beside **Export** for **General settings**. The **Minimap icon** checkbox applies to the whole profile. Choose a tooltip type to return to its own **Style & position** settings.

For a minimal unit tooltip, use **X** to remove unwanted sections. The optional `/ett simple` shortcut temporarily shows just the enabled unit text and health. It keeps spell bindings and target bars active. Click **Restore sections** in the header, repeat the command or reload to end it. This temporary choice stays out of exports.

Loot, item comparisons, trade and spell tooltips take priority over unit panels and fading copies. With EasyCast installed, hold its override key (**Ctrl** by default) to hide the extra unit information while keeping WoW’s own tooltips visible. Change the key under `/ec options`.

- Open **/ett** or click the minimap icon. Pick a tooltip type, arrange the rows, then choose **Edit** beside a row. Changes appear immediately in the preview and on matching tooltips. **Save** keeps them. **Cancel** restores the previous settings. Left-click the example above the preview to go forward or right-click to go back. In **World units**, choose **Hostile caster**, **Quest target** or **Party member**. The party example uses the world layout and friendly spells. Scroll to inspect large tooltips at their actual scale.
- **Export** copies all six saved layouts for this profile. Press Ctrl+C, then use **Import**, Ctrl+V and **Apply import** on the other character or computer. Reopen **Import** for **Undo import** during this session. Window positions and personal data stay local.
- **World units** can **Use unit frame settings**. New profiles start linked. Edit the shared layout on **Unit frames**. Uncheck the box to keep a separate world layout. Relinking remembers the separate version. Upgrading keeps existing independent layouts.
- Choose a flat, shaded, slim or unit frame health bar. Pick a border independently for health and mana, or leave **Match style** on. Set the height down to 1 px. The slim style and tracks under 12 px put numbers above the bar. **WoW health** keeps the built-in bar. Restricted values can also cause a fallback to WoW health.
- **Style & position** controls the background, border, outer spacing, width, scale and cursor placement. The **Transparency** slider works for every background on all six layouts. At 0% the background keeps its normal appearance. At 100% only the background disappears. Text, icons and borders stay visible. Clear **At cursor** on units for WoW placement. Choose **Left**, **Center** or **Right** for text. The name, level, details, health and mana each have their own alignment.
- Pick a text color with the swatch or enter six hex digits. Player names can follow class colors and item names can follow item quality. Choosing a custom color switches off the matching option. **Defaults** restores the original settings of the open section.
- A portrait, its name and its bars share one unit tooltip. Moving between them skips the fading copy. Items, trade and spell tooltips take priority.
- Slide X and Y from −50 to 250. Size ranges from 60% to 180%. The tooltip adjusts its height for wrapped lines, including quest objectives.
- Choose how long text stays visible, how quickly it fades and whether it follows the cursor during the fade. Set both times to zero for immediate dismissal. The fading copy keeps the measured frame size and contains readable text only. Live health, threat and spell indicators disappear when you leave a unit.
- **Defaults** resets the open editor. Default unit placement follows the pointer at X 112, Y 0 and 70% size with a 0 ms hold and 250 ms fade. Click **Save** to apply.
- Try **/ett test** over empty ground. **/ett status** reports settings. **/ett icon** toggles the minimap icon. **/ett reset** resets window and icon positions. Choose a character profile with **/ett profile Name**, then use **/reload**.

## Sections

![An earlier Sections preview with unit details, threat and spell bindings](docs/images/EasyTooltipForever_1.png)

Use the up and down arrows or drag a row by the three lines on the left. **X** removes it. Choose **Undo** to bring it back or add it from the **Library**. Only **Spacer** can appear more than once.

Edit a **Spacer** to choose **Blank space**, **Divider** or **Ornate divider**. Set the space before and after each line independently. For a single thin line, choose **Divider** and set both to zero. Spacers appear between visible rows. Older spacers keep their original height.

In **Name & level**, show or hide the name, level, class, race, guild, faction, PvP flag and other details. Set the name and level fonts separately. Select **Portrait** or **Target symbol** and adjust its side, scale and gap to the text. If the game restricts the text, it keeps its original display.

Open **/ett spells**, **/ett items**, **/ett buffs** or **/ett objects**. Edit the name row and check **Show icon**. Choose **Left** or **Right** and save. These tooltips keep the native display until you customize the layout. Clear **Use custom layout** under **Style & position** to return to WoW. An unavailable icon uses a symbol for the tooltip type. Unrecognized text goes into **Description**. Restricted text, loot, trade and comparisons keep WoW’s own display.

- In **Spells & abilities**, **School** uses available spell data and a list of common class spells and their localized ranks. The tooltip shows the school name alone, for example **Holy**. Unknown schools stay blank. To enable the custom spell layout, edit and save a section.
- In a section with several fields, use **Text element**. **Whole section** sets the shared style. Choose an element such as **Required level**, **Range** or **Stack count** to change its visibility, size, style, color or alignment. **Defaults** on a single element restores its section settings.
- In **Items**, use **Vendor price** or **Auction price** beside **Style & position** to jump directly to the respective editor when a supported price add-on is loaded. Select **Amount** to style the value independently. Right-click **Equipment** above the preview to see **Potion stack**. When Auctionator or Auctioneer supplies a visible **Vendor** amount, the custom layout hides the duplicate **Sell price · WoW**. Requirements and auction prices remain independent. WoW’s price returns if no vendor amount is shown, provided its row is enabled. To see both, edit **Sell price · WoW** and tick **Show even when the vendor price is visible**.
- With **Questie** loaded, arrange, style or remove its recognized quest titles and objectives under **World units**, **Items** and **World objects**. For a linked layout edit **Unit frames**. **Quest relevance** can use Questie’s objective icon. **Party quest progress** uses game data first and can fill in missing members from named Questie lines. Your own Questie lines stay separate. Restricted content keeps its original display.
- EasyPocket 1.1 uses **Items** for item shortcuts and **Spells & abilities** for spells, macros and pet actions.

Use **/ett portrait** or **/ett world** for unit layouts. Add **Mana** from the Library for mana users. Edit **EasyCast** to set attached icon size and icons per row, or **EasyThreat** for tooltip bar height. The leftmost position is the smallest size. Select **EasyCast** or **EasyThreat** next to a slider to use that add-on’s settings. EasyCast 1.6 supports 12–40 px spell icons. Name-row icons scale from 35% to 250%. **/et** and **/ec hints** control visibility. If hints are missing, check the **EasyCast** row and click **Restore sections** if shown, then type **/ec hover** while pointing at a unit.

- **Rare and elite** marks rare, elite, rare elite and world boss units.
- **Quest relevance** adds a marker when the client reports an active quest association. Names and objective counts already supplied by the game stay in place.
- Add **Party quest progress** from the **Library** on **Unit frames**, **World units**, **Items** or **World objects**. For linked unit layouts use **Unit frames**. Editing this section selects a party member or quest item example where available.
- On a party member, the default shows only that person’s remaining counts for shared quests. In **On party members**, choose their full progress, all party members or hide this section on players. Quest items and quest targets list the other party members with readable progress. Your own progress stays in its original line. EasyTooltip uses quest IDs or exact item objective matches from your quest log. Solo, raids and unknown progress leave the section empty.
- **Hunter** shows the beast family and an explicit taming verdict when readable in English or German. Otherwise it suggests checking Beast Lore.
- **Seen loot** remembers up to three items per creature type for up to 100 types this session. Only a single readable creature source counts. Items can vary. Turning this section off clears the history.

The order is saved per profile. Rows without data take up no space.

For the combined view, enable **Tooltip bars** in EasyThreat and **Spell hints** in EasyCast. EasyTooltip handles placement. Each add-on controls when its information appears.

### What would you add?

EasyTooltip could grow into a [tooltip framework for other add-ons](#optional-integration). They can already register a line of text that players can move or hide. [Ideas are very welcome](https://github.com/edwinvancleef577/EasyTooltipForever/issues). Which add-on would you like to see here, and what should it show when you hover a unit?

## Deutsch

Das Zahnrad neben **Export** öffnet die **Allgemeinen Einstellungen**. Das **Minimap-Symbol** gilt für das gesamte Profil. **Stil & Position** bleibt beim jeweiligen Tooltip.

Für eine reduzierte Anzeige die gewünschten Bereiche behalten und weitere mit **X** entfernen. Mit `/ett simple` vorübergehend nur Einheitentext und Gesundheit anzeigen, sofern diese Bereiche aktiv sind. Zauberbelegungen und Zielbalken bleiben aktiv. **Bereiche einblenden**, derselbe Befehl oder ein Neuladen beendet die Kurzansicht. Sie wird beim Export ausgelassen.

Beute, Gegenstandsvergleiche, Handel und Zaubertooltips haben Vorrang vor den eigenen Einheitenfenstern und ausblendendem Text. Mit EasyCast kannst du die Vorrangtaste (standardmäßig **Strg**) halten, um die Zusatzinfos auszublenden. WoWs eigene Tooltips bleiben sichtbar. Die Taste lässt sich unter `/ec options` ändern.

EasyTooltip zeigt Zauberbelegungen von EasyCast und Bedrohung von EasyThreat im selben Tooltip. Es funktioniert auch eigenständig.

Den Client beenden. Bei einer Neuinstallation den entpackten Ordner in `EasyTooltipForever` umbenennen und direkt in `Interface/AddOns` legen. Bei einem Update den vorhandenen Ordnernamen beibehalten, auch bei `easytooltip` oder `EasyToolip`. So bleiben die Einstellungen erhalten. Nur eine Kopie installieren und danach das Spiel neu starten. EasyCore ist enthalten.

- Mit **/ett** oder dem Minimap-Symbol die Einstellungen öffnen, den Tooltip wählen und die Bereiche anordnen. **Ändern** öffnet die Details. Änderungen erscheinen sofort in der Vorschau und im passenden Tooltip. Mit **Speichern** übernehmen oder mit **Abbrechen** verwerfen. Die Vorschau zeigt die tatsächliche Größe. Bei Bedarf scrollen. Oben per Linksklick zum nächsten Beispiel oder per Rechtsklick zurück wechseln. Unter **Welt** stehen **Zauberwirker**, **Questziel** und **Gruppenmitglied** zur Wahl. Das Gruppenmitglied zeigt das Weltlayout mit freundlichen Zaubern.
- Unter **Export** mit Strg+C alle sechs gespeicherten Layouts des Profils kopieren. Beim anderen Charakter oder am anderen PC unter **Import** mit Strg+V einfügen und übernehmen. Zum Rückgängigmachen in derselben Sitzung **Import** erneut öffnen. Fensterpositionen und persönliche Daten bleiben lokal.
- Unter **Welt** ist **Einstellungen der Porträts verwenden** für neue Profile aktiv. Das gemeinsame Layout unter **Porträts** bearbeiten. Für ein eigenes Weltlayout den Haken entfernen. Beim erneuten Verknüpfen bleibt das separate Layout gespeichert. Vorhandene getrennte Layouts bleiben beim Update erhalten.
- Bei **Gesundheit** eine flache, schattierte oder schmale Leiste oder den Stil der Einheitenfenster wählen. Für Gesundheit und Mana lassen sich Rand und Höhe getrennt einstellen, bis hinunter auf 1 px. Bei schmalem Stil und unter 12 px stehen die Zahlen über dem Balken. **WoW-LP** behält die normale Leiste. Auch bei geschützten Werten kann die WoW-Leiste erscheinen.
- Unter **Stil & Position** Rand, Hintergrund, Außenabstand, Breite, Größe und Position einstellen. **Transparenz** gilt für alle Hintergründe in jedem der sechs Layouts. 0 % erhält die normale Darstellung. Bei 100 % verschwindet nur der Hintergrund. Schrift, Symbole und Rand bleiben sichtbar. Für die WoW-Position bei Einheiten **Am Mauszeiger** ausschalten. Texte lassen sich **Links**, in der **Mitte** oder **Rechts** ausrichten. Für Name, Stufe, weitere Angaben, Gesundheit und Mana gilt jeweils eine eigene Ausrichtung.
- Die Textfarbe über das Farbfeld oder einen sechsstelligen Hexwert wählen. Für Spielernamen gibt es die Klassenfarbe, für Gegenstandsnamen die Farbe nach Qualität. Eine feste Farbe deaktiviert die jeweilige Option. **Standardwerte** stellt die ursprünglichen Einstellungen des geöffneten Bereichs wieder her.
- Standardporträt, Name und Balken teilen sich einen Einheitentooltip. Beim Wechsel innerhalb einer Einheit entfällt das Ausblenden. Gegenstands- und Zaubertooltips behalten Vorrang.
- Die Regler für X und Y reichen von −50 bis 250. Die Größe ist von 60 bis 180 % einstellbar. Bei Zeilenumbrüchen, etwa in Questzielen, passt sich die Höhe an.
- Verweildauer, Ausblendzeit und das Folgen beim Ausblenden sind getrennt einstellbar. Beide Zeiten auf null stellen, um sofort auszublenden. Beim Verlassen der Einheit verschwinden Lebensbalken, Bedrohung und Zaubersymbole. Der Rahmen behält seine Größe, nur der lesbare Text verblasst.
- **Standardwerte** setzt die geöffnete Seite zurück. Bei Einheiten folgt der Tooltip standardmäßig dem Mauszeiger mit X 112, Y 0, Größe 70 %, Verweildauer 0 ms und Ausblendzeit 250 ms. Mit **Speichern** übernehmen.
- **/ett test** zeigt eine Vorschau auf leerem Boden. **/ett status** zeigt die Einstellungen. **/ett icon** schaltet das Minimap-Symbol um. **/ett reset** setzt Fenster- und Symbolposition zurück. Mit **/ett profile Name** ein Profil wählen und mit **/reload** laden.

Mit den Pfeilen nach oben und unten oder über den Griff links sortieren. **X** entfernt die Zeile. Mit **Rückgängig** oder über die **Bibliothek** wieder hinzufügen. Nur **Abstand** darf mehrfach vorkommen.

Über **/ett portrait** oder **/ett world** die Einheiten bearbeiten. **Mana** aus der Bibliothek ergänzen. Unter **EasyCast** Symbolgröße und Anzahl pro Zeile einstellen, unter **EasyThreat** die Höhe der Tooltip-Balken. Ganz links steht der kleinste Wert. Über **EasyCast** bzw. **EasyThreat** neben dem Regler wieder die Werte des jeweiligen Add-ons übernehmen. EasyCast 1.6 unterstützt Zaubersymbole von 12 bis 40 px. Symbole in Namenszeilen lassen sich auf 35 bis 250 % skalieren. **/et** und **/ec hints** regeln die Sichtbarkeit. Bei fehlenden Symbolen die Zeile **EasyCast** prüfen und ggf. **Bereiche einblenden** wählen. Mit der Maus über der Einheit **/ec hover** eingeben.

Unter **Abstand** zwischen **Leerraum**, **Trennlinie** und **Ornament** wählen. Die Abstände vor und nach der Linie sind unabhängig. Für eine dünne Linie beide auf null setzen. Abstände erscheinen nur zwischen sichtbaren Bereichen.

Unter **Name & Stufe** Name, Stufe, Klasse, Volk, Gilde, Fraktion, PvP und weitere Angaben einzeln ein- oder ausblenden. Die Schrift für Name und Stufe separat wählen. Für **Porträt** und **Ziel** sind Seite, Größe und Textabstand einstellbar. Geschützte Texte bleiben in der WoW-Anzeige.

**/ett spells**, **/ett items**, **/ett buffs** oder **/ett objects** öffnen. In der Namenszeile **Symbol anzeigen** wählen, die Position auf **Links** oder **Rechts** setzen und speichern. Bis zur ersten Änderung bleibt der WoW-Tooltip erhalten. Unter **Stil & Position** das eigene Layout bei Bedarf deaktivieren. Bei fehlendem Bild erscheint ein allgemeines Symbol. Unbekannte Texte stehen unter **Beschreibung**. Bei geschützten Texten, Beute, Handel und Vergleichen bleibt die WoW-Anzeige sichtbar.

- Unter **Zauber & Fähigkeiten** nutzt **Magieschule** verfügbare Zauberdaten und eine Liste gängiger Klassenzauber samt lokalisierter Ränge. Im Tooltip steht nur der Name der Schule, etwa **Heilig**. Unbekannte Schulen bleiben leer. Zum Aktivieren einen Bereich bearbeiten und speichern.
- Bei mehreren Feldern im Bereich das **Textelement** wählen. **Gesamter Bereich** bestimmt den gemeinsamen Stil. Für **Benötigte Stufe**, **Reichweite** oder **Stapelgröße** lassen sich Sichtbarkeit, Größe, Stil, Farbe und Ausrichtung einzeln festlegen. **Standardwerte** stellt für ein einzelnes Element die Einstellungen des Bereichs wieder her.
- Unter **Gegenstände** bei geladenem Preis-Add-on **Händlerpreis** oder **Auktionspreis** neben **Stil & Position** wählen. Über **Betrag** den Wert getrennt gestalten. Per Rechtsklick auf **Ausrüstung** den **Trankstapel** anzeigen. Sobald ein sichtbarer Händlerpreis von Auctionator oder Auctioneer vorliegt, blendet das eigene Layout den doppelten **Verkaufspreis · WoW** aus. Anforderungen und Auktionspreis bleiben unabhängig. Fehlt der Händlerpreis, erscheint die aktivierte WoW-Zeile wieder. Für beide Preise unter **Verkaufspreis · WoW** die Option **Auch neben dem Händlerpreis anzeigen** wählen.
- Bei geladenem **Questie** lassen sich erkannte Questtitel und Ziele unter **Welt**, **Gegenstände** und **Weltobjekte** anordnen, gestalten oder entfernen. Verknüpfte Layouts unter **Porträts** bearbeiten. **Questbezug** kann das Zielsymbol von Questie verwenden. **Questfortschritt der Gruppe** ergänzt fehlende Spielangaben aus namentlich zugeordneten Questie-Zeilen. Die eigenen Ziele bleiben separat. Geschützte Inhalte behalten ihre ursprüngliche Darstellung.
- EasyPocket 1.1 verwendet **Gegenstände** für Items und **Zauber & Fähigkeiten** für Zauber, Makros und Begleiteraktionen.

- **Seltenheit** zeigt seltene Gegner, Elite, seltene Elite und Weltbosse.
- **Questbezug** kennzeichnet Einheiten mit gemeldetem Bezug zu einer aktiven Quest. Vorhandene Questziele bleiben stehen.
- **Questfortschritt der Gruppe** über die **Bibliothek** unter **Porträts**, **Welt**, **Gegenstände** oder **Weltobjekte** hinzufügen. Bei verknüpften Einheiten unter **Porträts** bearbeiten. Die Vorschau zeigt je nach Bereich ein Gruppenmitglied oder einen Questgegenstand.
- Bei Gruppenmitgliedern erscheint standardmäßig nur die fehlende Menge dieser Person für gemeinsame Quests. Unter **Gruppenmitglieder** stattdessen den ganzen Fortschritt der Person oder die gesamte Gruppe wählen oder den Bereich bei Spielern ausblenden. Questgegenstände und Questziele zeigen alle anderen Mitglieder mit lesbarem Fortschritt. Der eigene Fortschritt bleibt in der ursprünglichen Zeile. Die Zuordnung erfolgt über Quest-IDs oder genaue Gegenstandsnamen im Questlog. Allein, im Schlachtzug oder ohne lesbare Daten bleibt der Bereich leer.
- **Jäger** zeigt die Wildtierfamilie und lesbare Angaben zur Zähmbarkeit auf Deutsch oder Englisch. Ohne Bestätigung erscheint ein Hinweis auf Wildtierkunde.
- **Gesehene Beute** merkt sich pro Sitzung bis zu drei Gegenstände je Kreaturentyp für maximal 100 Typen. Es zählt nur eindeutig zugeordnete Beute. Abschalten löscht die Liste. Künftige Funde können abweichen.

Die Reihenfolge gilt pro Profil. Zeilen ohne Daten belegen keinen Platz.

Für die gemeinsame Ansicht in EasyThreat die Tooltip-Balken und in EasyCast die Zauberhinweise aktivieren. EasyTooltip übernimmt die Positionierung.

EasyTooltip könnte zu einem Framework für weitere Add-ons werden. Schon jetzt können andere Add-ons eine eigene Textzeile einfügen, die du verschieben oder ausblenden kannst. [Ideen sind sehr willkommen](https://github.com/edwinvancleef577/EasyTooltipForever/issues). Welche Information würdest du gerne direkt im Tooltip sehen?

## Optional integration

After login, register one plain text line per unique ID. Use a stable ID for the saved order. Return a short string of up to 256 bytes without markup or control characters, or nil to omit the row. The second argument to the callback is `world` or `portrait`. Avoid side effects. Results are cached briefly for the current unit. Duplicate and reserved IDs return false.

The optional fourth argument supplies plain sample text for the preview. Without it, the preview shows the section title. Players add new entries from the **Library**. The preview never calls your provider for sample data. Players can move, style or hide a registered line.

```lua
local api = EasyToolipAPI
if api and api.RegisterSection then
    api.RegisterSection("example_family", "Family", function(unit, context)
        if context == "world" and UnitCreatureFamily then
            return UnitCreatureFamily(unit)
        end
    end, "Wolf")
end
```

## License

See [LICENSE](LICENSE).
