![EasyTooltip Forever](.github/social-preview.jpg)

# EasyTooltip v1.2 for OctoWoW Forever

I built EasyTooltip mainly for my other two add-ons, [EasyCast](https://github.com/edwinvancleef577/EasyCastForever) and [EasyThreat](https://github.com/edwinvancleef577/EasyThreatForever). Hover an enemy to see your spell bindings and who has aggro in the same tooltip.

![An enemy tooltip with an EasyThreat aggro bar and EasyCast mouse bindings](docs/images/EasyTooltipForever_2.png)

EasyTooltip also works on its own. Set the position, size and fade separately for units in the world and on unit frames. Keep the tooltip beside your pointer as you move away, or let it fade in place.

**[Download EasyTooltip](https://github.com/edwinvancleef577/EasyTooltipForever/archive/refs/heads/main.zip)** · [Install](#install) · [Deutsch](#deutsch) · Interface 16001 · VanCleef

## Install

Close the client and extract the GitHub ZIP. For a new installation, rename the extracted folder to `EasyTooltipForever` and place it in `Interface/AddOns`. Check for `Interface/AddOns/EasyTooltipForever/EasyTooltipForever.toc`, then restart the game. EasyCore is included.

**Updating an existing installation?** Keep your current folder name, including `easytooltip` or `EasyToolip`, and update its contents in place. Each folder name has its own character settings. Install only one copy.

## Set up

Loot, item comparisons, trade and spell tooltips take priority over unit panels and fading copies. With EasyCast installed, hold its override key (**Ctrl** by default) to hide the extra unit information while keeping WoW’s own tooltips visible. Change the key under `/ec options`.

- Open **/ett** or click the minimap icon. Choose **At cursor** or **WoW default**. Automatic placement flips at screen edges. You can also choose a preferred corner.
- **World** and **Unit frames** have separate position, size, hold and fade settings. Open the portrait page directly with **/ett portrait**. Expand **Width and padding**. Use **Min. width** for more room and **Bottom padding** to leave extra space below the text. Defaults apply to the selected page. The minimap icon is shared.
- Under **Health**, choose between **Health bar**, **WoW health** and **Hide health**. Toggle current and maximum health numbers and percent separately. If the client restricts health values, the custom display falls back to the native bar. Each page keeps its own choices.
- The default portrait, name and bars share a dedicated unit tooltip. This keeps the name-only frame settings hint out of the unit text. Moving within the same unit skips the fading copy. On exit, the old name tooltip stays hidden until it clears or changes content. The health bar, threat rows and spells have separate spacing. Active item and spell tips take priority.
- Slide X and Y from −50 to 250. Size ranges from 60% to 180%. The tooltip adjusts its height for wrapped lines, including quest objectives.
- Choose how long text stays visible, how quickly it fades and whether it follows the cursor during the fade. Set both times to zero for immediate dismissal. The fading copy keeps the measured frame size and contains readable text only. Live health, threat and spell indicators disappear when you leave a unit.
- **Defaults** restores automatic cursor placement, X 112, Y 0, size 70%, hold 0 ms, fade 250 ms, follow on and minimap icon on. Updating preserves saved settings.
- Try **/ett test** over empty ground. **/ett status** reports settings. **/ett icon** toggles the minimap icon. **/ett reset** resets window and icon positions. Choose a character profile with **/ett profile Name**, then use **/reload**.

## Sections

![The Sections tab with a preview of unit details, threat and spell bindings](docs/images/EasyTooltipForever_1.png)

Open **/ett sections** or the **Sections** tab. Drag a name onto another name or use the arrows to reorder entries under the native unit description and health. The example uses fictional data for the built-in entries. Use **/et** or **/ec hints** here to adjust each contributor. Switch individual information rows on or off. EasyThreat and EasyCast keep their own visibility settings. Their buttons open the corresponding options. Other add-ons that write directly into the game tooltip stay in the native block.

- **Rare and elite** marks rare, elite, rare elite and world boss units.
- **Quest relevance** adds a marker when the client reports an active quest association. Names and objective counts already supplied by the game stay in place.
- **Hunter** shows the beast family and an explicit taming verdict when readable in English or German. Otherwise it suggests checking Beast Lore.
- **Seen loot** remembers up to three items per creature type for up to 100 types this session. Only a single readable creature source counts. Items can vary. Turning this section off clears the history.

If the client lacks a reading, that row can stay empty. The four built-in information rows are for world units. The order is saved per profile.

For the combined view, enable **Tooltip bars** in EasyThreat and **Spell hints** in EasyCast. EasyTooltip handles placement. Each add-on controls when its information appears.

### What would you add?

EasyTooltip could grow into a [tooltip framework for other add-ons](#optional-integration). They can already register a line of text that players can move or hide. [Ideas are very welcome](https://github.com/edwinvancleef577/EasyTooltipForever/issues). Which add-on would you like to see here, and what should it show when you hover a unit?

## Deutsch

Beute, Gegenstandsvergleiche, Handel und Zaubertooltips haben Vorrang vor den eigenen Einheitenfenstern und ausblendendem Text. Mit EasyCast kannst du die Vorrangtaste (standardmäßig **Strg**) halten, um die Zusatzinfos auszublenden. WoWs eigene Tooltips bleiben sichtbar. Die Taste lässt sich unter `/ec options` ändern.

Ich habe EasyTooltip vor allem für meine beiden Add-ons EasyCast und EasyThreat entwickelt. So siehst du Zauberbelegungen und Bedrohung direkt im selben Tooltip. Auch ohne diese Add-ons kannst du Position, Größe und Ausblendzeit für Einheiten in der Welt und auf Porträts getrennt einstellen. Beim Verlassen einer Einheit kann der Text der Maus folgen und dabei verblassen. Gegenstände und Zauber behalten ihre gewohnte Position.

Den Client beenden. Bei einer Neuinstallation den entpackten Ordner in `EasyTooltipForever` umbenennen und direkt in `Interface/AddOns` legen. Bei einem Update den vorhandenen Ordnernamen beibehalten, auch bei `easytooltip` oder `EasyToolip`. So bleiben die Einstellungen erhalten. Nur eine Kopie installieren und danach das Spiel neu starten. EasyCore ist enthalten.

- **/ett** oder das Minimap-Symbol öffnet die Einstellungen. Zwischen WoW-Standard und Mauszeiger wählen. Die automatische Position wechselt am Bildschirmrand die Seite. Alternativ eine bevorzugte Ecke wählen.
- **Welt** und **Porträts** haben eigene Einstellungen für Position, Größe, Verweildauer und Ausblendzeit. Mit **/ett portrait** direkt zu den Porträts wechseln. Unter **Breite und Abstand** Mindestbreite und Abstand unter dem Text anpassen. Standardwerte gelten für die gewählte Seite. Das Symbol wird gemeinsam genutzt.
- Unter **Am Mauszeiger** zwischen **LP-Leiste**, **WoW-LP** und **LP aus** wechseln. Zahlen und Prozent getrennt einstellen, jeweils für Welt und Porträts. Bei gesperrten Lebenswerten verwendet die eigene Anzeige die WoW-Leiste.
- Standardporträt, Name und Balken teilen sich einen eigenen Einheitentooltip. Der Hinweis auf die Rahmeneinstellungen am Namen entfällt. Beim Wechsel innerhalb einer Einheit entfällt das Ausblenden. Beim Verlassen bleibt der alte Namenstooltip bis zum Verschwinden oder Inhaltswechsel unsichtbar. Lebenspunkte, Bedrohung und Zauber haben eigene Abstände. Gegenstands- und Zaubertooltips behalten Vorrang.
- Die Regler für X und Y reichen von −50 bis 250. Die Größe ist von 60 bis 180 % einstellbar. Bei Zeilenumbrüchen, etwa in Questzielen, passt sich die Höhe an.
- Verweildauer, Ausblendzeit und das Folgen beim Ausblenden sind getrennt einstellbar. Beide Zeiten auf null stellen, um sofort auszublenden. Beim Verlassen der Einheit verschwinden Lebensbalken, Bedrohung und Zaubersymbole. Der Rahmen behält seine Größe, nur der lesbare Text verblasst.
- **Standardwerte** stellt die automatische Position am Mauszeiger mit X 112, Y 0, Größe 70 %, Verweildauer 0 ms und Ausblendzeit 250 ms wieder her. Folgen und Minimap-Symbol sind aktiv. Gespeicherte Einstellungen bleiben beim Aktualisieren erhalten.
- **/ett test** zeigt eine Vorschau auf leerem Boden. **/ett status** zeigt die Einstellungen. **/ett icon** schaltet das Minimap-Symbol um. **/ett reset** setzt Fenster- und Symbolposition zurück. Mit **/ett profile Name** ein Profil wählen und mit **/reload** laden.

Unter **/ett sections** oder **Bereiche** einen Namen auf einen anderen ziehen oder die Pfeile verwenden. Einheitentext und Gesundheit bleiben oben. Die Vorschau zeigt Beispiele. Über **/et** und **/ec hints** die jeweiligen Einstellungen öffnen. Andere Add-ons, die direkt in den WoW-Text schreiben, bleiben an ihrer Stelle. Die Schaltflächen für EasyThreat und EasyCast öffnen deren Optionen. Die Reihenfolge wird im Profil gespeichert.

- **Seltenheit** zeigt seltene Gegner, Elite, seltene Elite und Weltbosse.
- **Questbezug** kennzeichnet Einheiten mit gemeldetem Bezug zu einer aktiven Quest. Vorhandene Questziele bleiben stehen.
- **Jäger** zeigt die Wildtierfamilie und lesbare Angaben zur Zähmbarkeit auf Deutsch oder Englisch. Ohne Bestätigung erscheint ein Hinweis auf Wildtierkunde.
- **Gesehene Beute** merkt sich pro Sitzung bis zu drei Gegenstände je Kreaturentyp für maximal 100 Typen. Es zählt nur eindeutig zugeordnete Beute. Abschalten löscht die Liste. Künftige Funde können abweichen.

Diese vier Zusatzzeilen gelten für Einheiten in der Welt und benötigen lesbare Daten des Clients.

Für die gemeinsame Ansicht in EasyThreat die Tooltip-Balken und in EasyCast die Zauberhinweise aktivieren. EasyTooltip übernimmt die Positionierung.

EasyTooltip könnte zu einem Framework für weitere Add-ons werden. Schon jetzt können andere Add-ons eine eigene Textzeile einfügen, die du verschieben oder ausblenden kannst. [Ideen sind sehr willkommen](https://github.com/edwinvancleef577/EasyTooltipForever/issues). Welche Information würdest du gerne direkt im Tooltip sehen?

## Optional integration

After login, register one plain text line per unique ID. Use a stable ID for the saved order. Return a short string of up to 256 bytes without markup or control characters, or nil to omit the row. The second argument to the callback is `world` or `portrait`. Avoid side effects. Results are cached briefly for the current unit. Duplicate and reserved IDs return false.

```lua
local api = EasyToolipAPI
if api and api.RegisterSection then
    api.RegisterSection("example_family", "Family", function(unit, context)
        if context == "world" and UnitCreatureFamily then
            return UnitCreatureFamily(unit)
        end
    end)
end
```

## License

See [LICENSE](LICENSE).
