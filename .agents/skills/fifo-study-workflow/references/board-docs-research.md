# Board documentation research (KR260 / K26)

## Document map — where each fact lives
- Carrier schematic: `board_resources/kr260_schematic.pdf` (25 sheets; sheet 8 "08 - WD, LEDs" carries user LEDs UF1/UF2 + the watchdog).
- Connector->package-pin mapping and XDC port names: `board_resources/Kria_K26_SOM_Rev1.xdc` (e.g. `som240_1_d13` -> pkg F8, bank 66).
- Connector pinout tables, power-rail voltage ranges, device part (`XCK26-SFVC784-2LV-C/I`): DS987 (K26 SOM Data Sheet).
- Board connectors (USB JTAG/UART at CC J4, Pmod headers), board files, boot/LED table: UG1092 (KR260 User Guide).
- Verified Phase 0 bring-up facts (UF1/UF2 chain, polarity, IOSTANDARD, JTAG): `phase0/TODO_phase0.md` in the repo — cite it, don't re-derive.

## Pin/net claims: the three-source rule
Before constraining a board signal in XDC or naming it in RTL, verify against three independent sources:
1. the schematic (text layer; render the page when spatial connectivity matters),
2. the board XDC `PACKAGE_PIN` entries,
3. the datasheet connector pinout table.
Why: schematic text extraction shows net labels repeated across sheets; a label hit alone does not prove the FPGA-side package pin. Three sources agreeing = safe to constrain.

## PDF extraction recipe (this machine)
- Interpreter: `/usr/bin/python3` (system). The `python3` on PATH is a venv without pip; install packages with `/usr/bin/python3 -m pip install --user <pkg>`.
- Text: `pypdf` — `page.extract_text()` per page, dump to a scratch file, then grep it.
- Page renders for vision: `pymupdf` — `page.get_pixmap(dpi=200).save(png)`, then inspect with `read_file` (`ImageOptions`).
- Use a render when the question is topological (which net drives which gate/LED) — text extraction loses connectivity. Corroborate designator pairings and rail voltages against text extraction or a datasheet before constraining anything.

## AMD documentation pages
For AMD doc chapters, prefer fetching the document PDF from a distributor mirror (`mouser.com/pdfDocs`, `farnell` binaries) or using `search_web` — `docs.amd.com` chapter pages are JS-rendered.
