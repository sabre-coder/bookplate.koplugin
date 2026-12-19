# Bookplate · KOReader sleep screens

Preview a new sleep screen, try it for a few days and switch back. Choose a print below or use a PNG already on your reader. The picker works offline and is free.

If links don’t open on your reader, search GitHub for **bookplate.koplugin** on a phone or computer. Open the result from **sabre-coder** to use the links below.

<p><img src="prints/lamp.png" width="205" alt="Reading lamp on a pile of books"> <img src="prints/folio.png" width="205" alt="Herbarium with a botanical sprig"> <img src="prints/ridge.png" width="205" alt="Moon above mountains and a lake"></p>

[**Download the plugin**](https://github.com/sabre-coder/bookplate.koplugin/releases/download/v1.0.0/bookplate.koplugin.zip) · [Release notes](https://github.com/sabre-coder/bookplate.koplugin/releases/tag/v1.0.0) · [Use the prints on their own](#just-the-images)

[Preview a name or inscription](https://sabre-coder.github.io/ink-calendar/#lettering) for free. [How to save a named print](https://github.com/sabre-coder/bookplate.koplugin/blob/main/docs/named-print.md) covers the one-time licence for 3,000 satoshis or 0.001 ETH plus any network fees.

[See a named print and its price](https://buck-pack-check-au.heroicpeacock128.chatgpt.site/bookplate/koreader). The page includes an optional “Would you buy?” question until 3:38 pm Sydney time on 20 December 2026, where privacy settings allow. No sign-in or purchase is required. Buck counts views, link clicks and answers in aggregate.

For readers running KOReader. I tested the controls against a simulated interface and checked the [sleep screen code in KOReader v2026.07.1](https://github.com/koreader/koreader/blob/v2026.07.1/frontend/ui/screensaver.lua#L375-L410). Physical reader testing is still outstanding. The plugin has no effect on your stock reader software outside KOReader.

## Install and try a print

1. Exit KOReader. Unzip `bookplate.koplugin.zip` into your KOReader plugins folder. A typical path is `koreader/plugins/bookplate.koplugin/main.lua`. Check there is just one `bookplate.koplugin` folder in that path.
2. Start KOReader. Look for **Bookplate** in the Tools menu, including **More tools**. Choose **Reading lamp**, **Herbarium** or **Moon lake**.
3. Tap **Preview**. Close the image to return to the choices. **Cancel** leaves your sleep settings alone.
4. Choose **Use on sleep screen**, then **Use image**. Put the reader to sleep to check the fit. KOReader's existing crop and sleep message options still apply.

To use another image, tap **Choose a PNG…** and long-press its filename on a touch device. Select a trusted PNG up to 8 MiB, 4096 pixels on each side and 12 megapixels total. The picker checks the file header and size. KOReader handles decoding. Keep the selected file in place.

## Restore or uninstall

Open **Bookplate → Restore or review backup → Restore**. Even after several changes, this brings back the choice you had before the first switch. If you changed the image or mode elsewhere, Bookplate offers to forget its backup and keep your new settings. You can cancel that prompt.

Restore first if you are using a bundled image. Exit KOReader, remove the `bookplate.koplugin` folder and restart. If a chosen file has gone missing, choose another image or sleep mode in KOReader.

The picker saves the original mode and cover path under `sabre_bookplate_v1` in KOReader's settings. It changes `screensaver_type` and `screensaver_document_cover` on confirmation. It does not copy, rename, delete or upload your images.

## Just the images

Save the original [reading lamp](prints/lamp.png), [herbarium](prints/folio.png) or [moon lake](prints/ridge.png). Each is a 1264 × 1680 PNG for [personal use](ARTWORK.md). You can select one using KOReader's built-in custom image option without installing this plugin.

The [free calendar maker](https://sabre-coder.github.io/ink-calendar/) can resize the designs and add a month. To add your own inscription, use the [separate Bookplate editor](https://github.com/sabre-coder/bookplate#what-is-free) on your computer. Previewing your text is free. Exporting that editor's personalised prints costs 3,000 satoshis or 0.001 native ETH once, plus any wallet fees. The plugin accepts your own PNGs for free.

## Verify the download

Compare the ZIP's SHA-256 with the [published checksum](https://github.com/sabre-coder/bookplate.koplugin/blob/v1.0.0/SHA256SUMS). On macOS use `shasum -a 256 bookplate.koplugin.zip`. On Linux use `sha256sum bookplate.koplugin.zip`.

Run `lua tests/test.lua` with Lua 5.1 from the source repository for the simulated reader checks. To test a separate copy, pass its extracted plugin directory as an argument. The [code is MIT licensed](LICENSE). Separate [personal use terms](ARTWORK.md) apply to the artwork.
