# Georgian weapon names and parts

This terminology note supports the English/Georgian equipment interface. The two new weapons are named **Curved sword — მოხრილი ხმალი** and **Straight sword — სწორი მახვილი**. They are original game adaptations, not identified examples of a named historical subtype.

The supplied `samkv1.webp` and `samkve.webp` diagrams are visual references. Their captions are useful evidence of the diagram author's terminology, but do not by themselves verify an object's date, provenance, or an English equivalent. Uncertain readings remain below instead of becoming authoritative item names.

## Runtime contract

`localization/weapon_terms.gd` exposes `PART_LABELS`, mapping stable anatomy IDs to English translation keys. `localization/weapon_parts.csv` supplies their English and Georgian strings. Its header is `keys,en,ka`; research status is kept in this document so Godot does not interpret extra CSV columns as languages. Weapon display-name translations live in `localization/messages.csv`.

An anatomical part is not necessarily a separate node, material, physics body, or inventory component. Both swords can retain blade, handle, guard, and pommel as authoring concepts while rendering as one assembled mesh.

| Stable ID | English UI | Georgian UI | Status / usage |
|---|---|---|---|
| `blade` | Blade | პირი | Supported by the museum-authored ethnographic dictionary. [1] |
| `grip` | Handle | ტარი | Uses the general handle term; the internal ID identifies the hand-held portion. [1] |
| `guard` | Crossguard | ვადაჯვარი | The cross-shaped hand protection at the blade/handle junction. [1] |
| `pommel` | Pommel | ტარის თავი | Deliberately descriptive modern UI wording, “head/end of the handle.” The dictionary's historical term is ვაშლი; the uploaded diagram uses a different label at the end of the handle. [1] |
| `fuller` | Fuller | ღარი | The longitudinal groove in the blade. [1] |
| `spine` | Spine | ყუა | The unsharpened back of a single-edged blade. It should not be labelled as an unsharpened edge on the double-edged straight sword. [1] |
| `edge` | Cutting edge | ფხა | The sharpened cutting edge. [1] |
| `point` | Point | წვერი | Plain-language tip; the dictionary also gives ნესტარი in this sword context. [1] |
| `rivet` | Grip rivet | დვარი | A fastener securing the handle, not a fuller or decorative gemstone. [1] |

The English equivalents describe the corresponding anatomy; they are project translations of the Georgian source, not English quotations from it. The F7 panel filters these labels through the selected item's part IDs, including the spine only on the curved sword. A future clickable diagram must likewise mark only features present on the selected asset.

## Sword, straight sword, and dagger

The military dictionary describes **მახვილი** as a straight, broad, double-edged cutting/thrusting weapon. That supports the name chosen for this project's double-edged straight sword. [2]

**ხმალი** is also used broadly for swords in Georgian sources. The ethnographic dictionary includes multiple shapes and named traditions, so “ხმალი always means curved, and მახვილი always means something entirely different” would be too rigid. The project uses the explicit adjective in **მოხრილი ხმალი** to identify its curved, single-edged model. [1][2]

**ხანჯალი** is translated as **Dagger**. It remains a separate weapon category; including the word in the glossary does not add a third model, and a dagger is not being counted as one of the requested two swords. The ethnographic dictionary describes its handle, blade, scabbard, and groove variants separately. [3]

Do not rename either prototype **გორდა**, **დავითფერული**, or **თუშური ორლესული** solely because its silhouette resembles a diagram. Names such as these can involve provenance, marks, construction, and regional terminology beyond the visible curve. The national encyclopedia's Gorda entry, for example, discusses characteristic marks as well as shape. [4]

## Readings of the supplied parts diagram

The title reads **ვადაჯვრიანი ხმალი**. The following is a transcription of visible labels, not a claim that every synonym has been independently verified.

| Diagram label | Reading / handling in this project |
|---|---|
| კოტა | The pointer reaches the handle end. The dictionary uses this word for the grip/handle material, so it is not adopted as an unqualified translation of “pommel.” [1] |
| ტარი | Handle; used in the interface. |
| დვარი | Handle rivet; used in the glossary. |
| ვადი, ჯვარედი | Diagram's terms at the guard; runtime uses the dictionary-supported ვადაჯვარი. |
| ნიღრი, ყუა | Diagram's back-edge labels; runtime uses ყუა. No unsupported English mapping for ნიღრი is added. |
| ღარი | Fuller. The small type can resemble ლარი at this resolution; the groove context and source terminology support ღარი. |
| პირი, შუფრა | Diagram's blade/edge labels. Runtime distinguishes the whole blade (პირი) from its sharpened edge (ფხა). შუფრა stays a reference synonym pending a dedicated source check. |
| შაშარი, საშარე | Diagram marks a region near the tip; the dictionary describes შაშარი as a double-edged tip region. This is not a synonym for the entire blade. [1] |
| ნესტარი | The tip; runtime uses the plainer წვერი. |

The section headed **განივკვეთი** shows groove cross-sections. The readings **ცალღარა**, **ორღარა**, and **სამღარა** correspond to the one-, two-, and three-groove illustrations. The first appears to read **ცერღარა**; its precise technical interpretation is left unverified rather than assigned an invented English subtype.

## Readings of the supplied types diagram

The headings are **ხმალი (ძირითადი სახეები)** and **მახვილი (ძირითადი სახეები)**. Clearly legible names include **დაშნა**, **ჭოლაური**, **გორდა**, **დავითფერული**, **თუშური ორლესული**, **ორპირი**, and **აფთი, შუბმახვილა**. These are retained as reference labels, not assigned to the prototype meshes.

The second curved-weapon caption contains **საბარკალი**; the preceding short name is too small to confidently distinguish **ნიბჩა** from **ნიჩბა**. A third curved example is explicitly marked **- ? -** in the image and remains unidentified. The second straight-weapon caption appears to end in **მახვილა**, but its complete reading needs a clearer source. No confident translation is invented for either label.

The upright sickle-shaped example is labelled **ხეთური ხმალი**. The lower photographs carry Bronze Age/early Iron Age date captions. These inclusions show that the sheet spans different places and periods; they are not evidence that all illustrated weapons belong in the game's medieval Georgian equipment set. The dates printed in the reference have not been independently authenticated here.

## Font coverage

A Godot 4.7.2 headless probe of the built-in `ThemeDB.fallback_font` identified **Open Sans SemiBold** and found no glyphs for the 33 modern Georgian letters U+10D0 through U+10F0. Therefore Georgian text must not depend on that built-in font or on the user's Windows fonts. The locale implementation bundles Noto Sans Georgian with its OFL notice and configures it as a fallback. Glyph checks should use the actual configured font after the locale manager is ready.

## Sources and verification scope

1. Georgian National Museum, *Ethnographic Dictionary of Georgian Material Culture*, entry **ხმალი**, hosted by the National Library of Georgia: <https://www.nplg.gov.ge/wikidict/index.php/ხმალი>. The source identifies the sword's major components and terminology. English UI equivalents are this project's translations.
2. *Georgian Military Encyclopedic Dictionary*, entry **მახვილი**, hosted by the National Library of Georgia: <https://www.nplg.gov.ge/wikidict/index.php/მახვილი>.
3. Georgian National Museum, *Ethnographic Dictionary of Georgian Material Culture*, entry **ხანჯალი**, hosted by the National Library of Georgia: <https://www.nplg.gov.ge/wikidict/index.php/ხანჯალი>.
4. Georgian Encyclopedia, entry **გორდა**: <https://georgianencyclopedia.ge/ka/form/1934>.

The National Library also catalogues Tamaz Mchedlidze's *საქართველოს სიმბოლიკა* (2009), whose third part contains weapon diagrams: <https://dspace.nplg.gov.ge/handle/1234/9483>. The PDF could not be retrieved through the available research service during this check, so the uploaded images are not attributed to that book as a confirmed fact.

Research checked 7 December 2026. These labels remain open to correction by the Georgian-speaking author or a weapons specialist, especially the explicitly unresolved diagram readings.
