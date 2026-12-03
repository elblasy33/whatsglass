/*
 * WhatsGlass — WhatsApp Web enhancement layer.
 *
 * Canonical source shared by the standalone app (loaded from Qt resources) and
 * the Plasma widget (embedded by tools/gen_plasmoid_inject.py). It is injected
 * on every load and re-applied with window.__whatsGlass.apply(cfg).
 *
 * cfg = { glass: bool, opacity: number (content alpha 0..1), privacy: bool, compact: bool, lang: "ar" | "en" }
 *
 * Design rules:
 *  - Never depend on WhatsApp's hashed class names; anchor on stable ids
 *    (#app, #side, #pane-side, #main) and on DOM order.
 *  - Only add our own "wg-*" classes / elements, so WhatsApp's React tree is
 *    never fought over.
 */
(function () {
    if (window.__whatsGlass) {
        return;
    }

    const STYLE_ID = "whatsglass-injected-style";
    const BACK_BTN_ID = "whatsglass-back-btn";
    const PANE_CLASSES = ["wg-two-root", "wg-side-pane", "wg-main-pane", "wg-drawer-pane", "wg-nav-pane", "wg-fluid"];

    const LABELS = {
        en: { back: "Back to chats" },
        ar: { back: "رجوع للمحادثات" }
    };

    const state = {
        glass: true,
        opacity: 0.72,
        privacy: false,
        compact: false,
        lang: "en",
        chatOpen: false,
        loggedIn: false
    };

    const BACK_ICON = '<svg viewBox="0 0 24 24" width="22" height="22" aria-hidden="true">'
        + '<path fill="currentColor" d="M15.4 5.4 14 4l-8 8 8 8 1.4-1.4L8.8 12z"/></svg>';

    const CSS = `
        /* Slim translucent scrollbars */
        ::-webkit-scrollbar { width: 6px !important; height: 6px !important; }
        ::-webkit-scrollbar-track { background: transparent !important; }
        ::-webkit-scrollbar-thumb { background: rgba(255, 255, 255, 0.20) !important; border-radius: 999px !important; }
        ::-webkit-scrollbar-thumb:hover { background: rgba(255, 255, 255, 0.36) !important; }

        /* =========================================================
         *  QR CODE LOGIN PAGE
         *  WhatsApp ships it with min-width 580px / 466px and centres it,
         *  which clips both sides in a narrow widget. Its class names are
         *  hashed, so the layout is fixed structurally and elements are
         *  tagged by measurement (wg-squeeze / wg-card, see tagLoginPage).
         * ========================================================= */
        html.wg-login-page,
        html.wg-login-page body {
            overflow-y: auto !important;
            overflow-x: hidden !important;
        }
        html.wg-login-page .app-wrapper-web > div,
        html.wg-login-page .app-wrapper-web > div * {
            min-width: 0 !important;
            max-width: 100% !important;
            box-sizing: border-box !important;
        }
        html.wg-login-page .app-wrapper-web > div {
            width: 100% !important;
            padding: 12px !important;
        }
        html.wg-login-page .app-wrapper-web > div .wg-squeeze {
            padding-left: 16px !important;
            padding-right: 16px !important;
        }
        html.wg-login-page.wg-glass,
        html.wg-login-page.wg-glass body,
        html.wg-login-page.wg-glass #app,
        html.wg-login-page.wg-glass .app-wrapper-web,
        html.wg-login-page.wg-glass .app-wrapper-web > div {
            background: transparent !important;
            background-color: transparent !important;
        }
        html.wg-login-page.wg-glass .app-wrapper-web > div *:not([data-testid="link-device-qr-code"]):not([data-testid="link-device-qr-code"] *) {
            background-color: transparent !important;
            color: #e9edef !important;
            border-color: rgba(255, 255, 255, 0.10) !important;
            box-shadow: none !important;
        }
        html.wg-login-page.wg-glass .app-wrapper-web > div .wg-card.wg-card.wg-card {
            background-color: rgba(16, 22, 38, 0.55) !important;
            border: 1px solid rgba(255, 255, 255, 0.12) !important;
            border-radius: 18px !important;
        }
        html.wg-login-page.wg-glass .app-wrapper-web > div [data-testid$="_link"],
        html.wg-login-page.wg-glass .app-wrapper-web > div [data-testid$="-link"],
        html.wg-login-page.wg-glass .app-wrapper-web > div [data-testid="wa-logo"],
        html.wg-login-page.wg-glass .app-wrapper-web > div [data-testid="wa-wordmark"] {
            color: #25d366 !important;
        }
        /* The QR itself stays black-on-white so phones can scan it */
        html.wg-login-page [data-testid="link-device-qr-code"] {
            background: #ffffff !important;
            border-radius: 14px !important;
            padding: 8px !important;
            box-shadow: 0 8px 28px rgba(0, 0, 0, 0.38) !important;
        }

        /* Startup splash / loading screen: dark instead of a white flash.
         * WhatsApp stacks two splash screens (the static one and React's) and
         * relies on the top one hiding the other, so it must stay opaque —
         * a translucent splash showed both, doubled and offset. */
        html.wg-glass:not(.wg-logged-in),
        html.wg-glass:not(.wg-logged-in) body,
        html.wg-glass:not(.wg-logged-in) #app {
            background: transparent !important;
            --startup-background: rgb(12, 16, 28) !important;
            --startup-background-rgb: 12, 16, 28 !important;
            --startup-icon: rgba(233, 237, 239, 0.35) !important;
            --primary-title: #e9edef !important;
            --secondary-lighter: rgba(233, 237, 239, 0.6) !important;
            --progress-background: rgba(255, 255, 255, 0.14) !important;
            --progress-primary: #25d366 !important;
        }

        /* =========================================================
         *  FROSTED GLASS MODE (logged-in UI — CSS variables only)
         * ========================================================= */
        html.wg-logged-in.wg-glass,
        html.wg-logged-in.wg-glass body,
        html.wg-logged-in.wg-glass #app,
        html.wg-logged-in.wg-glass .app-wrapper-web {
            background: transparent !important;
            background-color: transparent !important;
            --app-background: transparent !important;
            --app-background-deeper: transparent !important;
            --app-background-stripe: transparent !important;
            --startup-background: rgba(12, 16, 28, var(--wg-bg-alpha, 0.58)) !important;
            --intro-background: rgba(14, 19, 34, calc(var(--wg-bg-alpha, 0.58) * 0.65)) !important;
            --background-default: rgba(16, 22, 38, calc(var(--wg-bg-alpha, 0.58) * 0.55)) !important;
            --background-default-active: rgba(255, 255, 255, 0.12) !important;
            --background-default-hover: rgba(255, 255, 255, 0.08) !important;
            --panel-background: rgba(16, 22, 38, calc(var(--wg-bg-alpha, 0.58) * 0.65)) !important;
            --panel-background-deeper: rgba(12, 17, 30, calc(var(--wg-bg-alpha, 0.58) * 0.72)) !important;
            --panel-background-colored: rgba(16, 22, 38, calc(var(--wg-bg-alpha, 0.58) * 0.68)) !important;
            --panel-header-background: rgba(18, 24, 42, calc(var(--wg-bg-alpha, 0.58) * 0.75)) !important;
            --navbar-background: rgba(12, 17, 30, calc(var(--wg-bg-alpha, 0.58) * 0.72)) !important;
            --conversation-panel-background: rgba(10, 14, 24, calc(var(--wg-bg-alpha, 0.58) * 0.52)) !important;
            --compose-panel-background: rgba(16, 22, 38, calc(var(--wg-bg-alpha, 0.58) * 0.75)) !important;
            --rich-text-panel-background: rgba(16, 22, 38, calc(var(--wg-bg-alpha, 0.58) * 0.75)) !important;
            --search-container-background: rgba(16, 22, 38, calc(var(--wg-bg-alpha, 0.58) * 0.45)) !important;
            --search-input-container-background: transparent !important;
            --search-input-background: rgba(255, 255, 255, 0.09) !important;
            --compose-input-background: rgba(255, 255, 255, 0.10) !important;
            --compose-input-border: rgba(255, 255, 255, 0.14) !important;
            --border-list: rgba(255, 255, 255, 0.08) !important;
            --border-panel: rgba(255, 255, 255, 0.10) !important;
            --border-strong: rgba(255, 255, 255, 0.14) !important;
            /* Bubbles follow the content transparency too, but stay more opaque than panels for readability */
            --incoming-background: rgba(28, 36, 56, calc(var(--wg-bubble-alpha, 0.84) - 0.02)) !important;
            --incoming-background-deeper: rgba(22, 29, 46, calc(var(--wg-bubble-alpha, 0.84) + 0.04)) !important;
            --outgoing-background: rgba(16, 98, 72, var(--wg-bubble-alpha, 0.84)) !important;
            --outgoing-background-deeper: rgba(13, 82, 60, calc(var(--wg-bubble-alpha, 0.84) + 0.04)) !important;
            --system-message-background: rgba(20, 27, 45, calc(var(--wg-bubble-alpha, 0.84) - 0.06)) !important;
            --dropdown-background: rgba(20, 26, 44, 0.96) !important;
            --modal-backdrop: rgba(8, 12, 22, 0.65) !important;
            --modal-background: rgba(20, 26, 44, 0.96) !important;
        }
        html.wg-logged-in.wg-glass [data-asset-chat-background-dark],
        html.wg-logged-in.wg-glass [data-asset-chat-background-light] {
            opacity: 0.08 !important;
        }

        /* =========================================================
         *  SINGLE-COLUMN (MOBILE-LIKE) COMPACT MODE
         *  Panes are tagged by DOM order around #side:
         *    [nav-pane] [side-pane] [main-pane] [drawer-pane...]
         * ========================================================= */
        html.wg-logged-in.wg-compact,
        html.wg-logged-in.wg-compact body,
        html.wg-logged-in.wg-compact #app,
        html.wg-logged-in.wg-compact .wg-fluid,
        html.wg-logged-in.wg-compact #side {
            min-width: 0 !important;
            max-width: 100% !important;
        }
        html.wg-logged-in.wg-compact body {
            overflow-x: hidden !important;
        }
        /* WhatsApp's pane row has min-width: 748px: between the compact breakpoint
         * and 748px that meant a sideways scrollbar. Let the panes shrink instead. */
        html.wg-logged-in .wg-two-root,
        html.wg-logged-in .wg-fluid {
            min-width: 0 !important;
            max-width: 100% !important;
        }
        html.wg-logged-in.wg-compact .wg-two-root {
            min-width: 0 !important;
            width: 100% !important;
            max-width: 100% !important;
        }

        /* WhatsApp's overlay drawers (settings, new chat, profile… = drawer-left /
         * drawer-middle, and drawer-fullscreen) sit at wide-layout offsets with a
         * left border: closed, they drew two stray vertical lines over the chat;
         * open, they covered only part of the column. */
        html.wg-logged-in.wg-compact [data-testid="drawer-left"],
        html.wg-logged-in.wg-compact [data-testid="drawer-middle"] {
            border-left-color: transparent !important;
            border-right-color: transparent !important;
        }
        html.wg-logged-in.wg-compact .wg-overlay-open {
            position: absolute !important;
            inset-inline-start: 0 !important;
            top: 0 !important;
            width: 100% !important;
            max-width: 100% !important;
            min-width: 0 !important;
            height: 100% !important;
            flex: none !important;
        }
        html.wg-logged-in.wg-compact [data-testid="drawer-fullscreen"] {
            inset-inline-start: 0 !important;
            width: 100% !important;
        }
        html.wg-logged-in.wg-compact.wg-any-overlay #${BACK_BTN_ID} {
            display: none !important;
        }

        /* Crowded chat header: least important actions are folded by fitHeader() */
        html.wg-logged-in.wg-compact #main header .wg-hdr-hidden {
            display: none !important;
        }

        /* Chat list view */
        html.wg-logged-in.wg-compact:not(.wg-chat-open) .wg-main-pane,
        html.wg-logged-in.wg-compact:not(.wg-chat-open) .wg-drawer-pane {
            display: none !important;
        }
        html.wg-logged-in.wg-compact:not(.wg-chat-open) .wg-side-pane {
            flex: 1 1 auto !important;
            width: auto !important;
            max-width: 100% !important;
            min-width: 0 !important;
            animation: wg-pane-back 0.2s ease-out;
        }

        /* Conversation view */
        html.wg-logged-in.wg-compact.wg-chat-open .wg-side-pane,
        html.wg-logged-in.wg-compact.wg-chat-open .wg-nav-pane {
            display: none !important;
        }
        html.wg-logged-in.wg-compact.wg-chat-open .wg-main-pane {
            flex: 1 1 100% !important;
            width: 100% !important;
            max-width: 100% !important;
            min-width: 0 !important;
            animation: wg-pane-in 0.2s ease-out;
        }

        /* Contact info / search / media drawer takes the whole column instead of squeezing the chat */
        html.wg-logged-in.wg-compact.wg-chat-open.wg-drawer-open .wg-main-pane {
            display: none !important;
        }
        html.wg-logged-in.wg-compact.wg-chat-open.wg-drawer-open .wg-drawer-pane {
            flex: 1 1 100% !important;
            width: 100% !important;
            max-width: 100% !important;
            min-width: 0 !important;
            animation: wg-pane-in 0.2s ease-out;
        }

        @keyframes wg-pane-in {
            from { opacity: 0; transform: translateX(var(--wg-slide, 28px)); }
            to   { opacity: 1; transform: none; }
        }
        @keyframes wg-pane-back {
            from { opacity: 0; transform: translateX(calc(var(--wg-slide, 28px) * -0.6)); }
            to   { opacity: 1; transform: none; }
        }
        html.wg-rtl { --wg-slide: -28px; }
        @media (prefers-reduced-motion: reduce) {
            html.wg-compact .wg-side-pane,
            html.wg-compact .wg-main-pane,
            html.wg-compact .wg-drawer-pane { animation: none !important; }
        }

        /* Back button: sits at the start edge of the chat header, follows RTL */
        #${BACK_BTN_ID} {
            position: fixed;
            top: var(--wg-back-top, 12px);
            left: 8px;
            right: auto;
            z-index: 99999;
            display: none;
            align-items: center;
            justify-content: center;
            width: 36px;
            height: 36px;
            padding: 0;
            margin: 0;
            border-radius: 50%;
            border: 1px solid rgba(255, 255, 255, 0.16);
            background: rgba(22, 30, 50, 0.72);
            -webkit-backdrop-filter: blur(10px);
            backdrop-filter: blur(10px);
            color: #e9edef;
            cursor: pointer;
            box-shadow: 0 2px 10px rgba(0, 0, 0, 0.30);
            transition: background 0.15s ease, color 0.15s ease, transform 0.12s ease;
        }
        html.wg-rtl #${BACK_BTN_ID} { left: auto; right: 8px; }
        html.wg-rtl #${BACK_BTN_ID} svg { transform: scaleX(-1); }
        #${BACK_BTN_ID}:hover { background: #25d366; color: #0b141a; border-color: transparent; }
        #${BACK_BTN_ID}:active { transform: scale(0.92); }
        #${BACK_BTN_ID}:focus-visible { outline: 2px solid #25d366; outline-offset: 2px; }

        html.wg-logged-in.wg-compact.wg-chat-open:not(.wg-drawer-open) #${BACK_BTN_ID} {
            display: inline-flex;
        }
        html.wg-logged-in.wg-compact.wg-chat-open #main header {
            padding-inline-start: 52px !important;
        }

        /* =========================================================
         *  PRIVACY BLUR MODE
         *  Anchored on roles and dir attributes (stable), not on WhatsApp's
         *  old .message-in/.message-out classes, which no longer exist.
         *  Hovering an item reveals it.
         * ========================================================= */
        /* Chat list: names, last-message previews, avatars */
        html.wg-logged-in.wg-privacy #pane-side [role="row"] span[dir],
        html.wg-logged-in.wg-privacy #pane-side [role="row"] span[title],
        html.wg-logged-in.wg-privacy #pane-side [role="row"] img,
        html.wg-logged-in.wg-privacy #pane-side [role="listitem"] span[dir],
        html.wg-logged-in.wg-privacy #pane-side [role="listitem"] span[title],
        html.wg-logged-in.wg-privacy #pane-side [role="listitem"] img,
        /* Open chat: header name / status, avatar, every message row */
        html.wg-logged-in.wg-privacy #main header span[dir],
        html.wg-logged-in.wg-privacy #main header span[title],
        html.wg-logged-in.wg-privacy #main header img,
        html.wg-logged-in.wg-privacy #main [role="row"],
        html.wg-logged-in.wg-privacy [data-testid="msg-container"],
        html.wg-logged-in.wg-privacy [data-testid="cell-frame-container"] {
            filter: blur(7px) !important;
            transition: filter 0.18s ease !important;
        }
        html.wg-logged-in.wg-privacy #pane-side [role="row"]:hover span[dir],
        html.wg-logged-in.wg-privacy #pane-side [role="row"]:hover span[title],
        html.wg-logged-in.wg-privacy #pane-side [role="row"]:hover img,
        html.wg-logged-in.wg-privacy #pane-side [role="listitem"]:hover span[dir],
        html.wg-logged-in.wg-privacy #pane-side [role="listitem"]:hover span[title],
        html.wg-logged-in.wg-privacy #pane-side [role="listitem"]:hover img,
        html.wg-logged-in.wg-privacy #main header:hover span[dir],
        html.wg-logged-in.wg-privacy #main header:hover span[title],
        html.wg-logged-in.wg-privacy #main header:hover img,
        html.wg-logged-in.wg-privacy #main [role="row"]:hover,
        html.wg-logged-in.wg-privacy [data-testid="msg-container"]:hover,
        html.wg-logged-in.wg-privacy [data-testid="cell-frame-container"]:hover {
            filter: blur(0px) !important;
        }
    `;

    const root = document.documentElement;

    function label(key) {
        const table = LABELS[state.lang] || LABELS.en;
        return table[key] || LABELS.en[key];
    }

    function ensureStyle() {
        if (!document.getElementById(STYLE_ID)) {
            const el = document.createElement("style");
            el.id = STYLE_ID;
            el.textContent = CSS;
            (document.head || root).appendChild(el);
        }
    }

    function ensureBackButton() {
        let btn = document.getElementById(BACK_BTN_ID);
        if (!btn && document.body) {
            btn = document.createElement("button");
            btn.id = BACK_BTN_ID;
            btn.type = "button";
            btn.innerHTML = BACK_ICON;
            btn.addEventListener("click", function (e) {
                e.preventDefault();
                e.stopPropagation();
                closeCompactChat();
            });
            document.body.appendChild(btn);
        }
        if (btn) {
            const text = label("back") + " (Esc)";
            if (btn.title !== text) {
                btn.title = text;
                btn.setAttribute("aria-label", label("back"));
            }
        }
    }

    /* WhatsApp's UI direction follows its own language setting, not ours. */
    function detectDirection() {
        const probe = document.getElementById("app") || document.body;
        const rtl = !!probe && window.getComputedStyle(probe).direction === "rtl";
        root.classList.toggle("wg-rtl", rtl);
    }

    /* ---------------------------------------------------------------
     *  Pane tagging
     * --------------------------------------------------------------- */
    let paneRow = null;
    let paneSignature = "";

    function clearPaneTags() {
        document.querySelectorAll("." + PANE_CLASSES.join(",.")).forEach(function (el) {
            el.classList.remove.apply(el.classList, PANE_CLASSES);
        });
        paneRow = null;
        paneSignature = "";
    }

    function signatureOf(row) {
        return row.childElementCount + ":" + Array.from(row.children).map(function (c) {
            return c.tagName;
        }).join(",");
    }

    function isFloating(el) {
        const pos = window.getComputedStyle(el).position;
        return pos === "absolute" || pos === "fixed";
    }

    function locatePaneRow(side) {
        // Walk up from #side to the horizontal row that holds the panes side by side.
        let sideColumn = side;
        let row = side.parentElement;
        while (row && row !== document.body) {
            const style = window.getComputedStyle(row);
            const visibleKids = Array.from(row.children).filter(function (c) {
                const r = c.getBoundingClientRect();
                return r.width > 0 && r.height > 100;
            });
            if ((style.display === "flex" || row.classList.contains("two")) && visibleKids.length >= 2) {
                return { row: row, sideColumn: sideColumn };
            }
            sideColumn = row;
            row = row.parentElement;
        }
        return null;
    }

    function tagWhatsAppPanes() {
        const side = document.getElementById("side");
        if (!side) {
            if (paneRow) clearPaneTags();
            return;
        }
        // While the widget is collapsed the page is 0px wide: nothing can be measured.
        if (window.innerWidth < 50) return;
        if (paneRow && paneRow.isConnected && paneRow.contains(side) && signatureOf(paneRow) === paneSignature) {
            updateDrawerState();
            return;
        }

        // Every hiding rule is keyed on our pane classes, so once they are cleared
        // all panes are laid out again and can be measured.
        clearPaneTags();
        const found = locatePaneRow(side);
        if (found) {
            const row = found.row;
            row.classList.add("wg-two-root");
            found.sideColumn.classList.add("wg-side-pane");
            let seenSide = false;
            let seenMain = false;
            Array.from(row.children).forEach(function (child) {
                if (child === found.sideColumn) { seenSide = true; return; }
                // Overlays (full-screen drawer, toast container…) are left alone.
                if (isFloating(child)) return;
                if (child.dataset && child.dataset.testid === "drawer-right") {
                    child.classList.add("wg-drawer-pane");
                    return;
                }
                if (!seenSide) {
                    child.classList.add("wg-nav-pane");
                } else if (!seenMain) {
                    // Skip tiny helper nodes that may sit between the list and the chat.
                    if (child.getBoundingClientRect().width < 100 && !child.querySelector("#main")) return;
                    child.classList.add("wg-main-pane");
                    seenMain = true;
                } else {
                    child.classList.add("wg-drawer-pane");
                }
            });
            for (let el = row.parentElement; el && el !== document.body; el = el.parentElement) {
                el.classList.add("wg-fluid");
            }
            paneRow = row;
            paneSignature = signatureOf(row);
        }
        updateDrawerState();
    }

    const OVERLAY_DRAWERS = ['[data-testid="drawer-left"]', '[data-testid="drawer-middle"]', '[data-testid="drawer-fullscreen"]'];

    function hasContent(el) {
        return el.childElementCount > 0 && (el.textContent || "").trim().length > 0;
    }

    function updateOverlayState() {
        let any = false;
        document.querySelectorAll(OVERLAY_DRAWERS.join(",")).forEach(function (d) {
            const open = hasContent(d);
            // drawer-fullscreen is already absolutely positioned; it only needs widening.
            d.classList.toggle("wg-overlay-open", open && d.dataset.testid !== "drawer-fullscreen");
            if (open) any = true;
        });
        root.classList.toggle("wg-any-overlay", any);
    }

    /* Hide header actions from the least important (leftmost in reading order)
     * until the chat title has room. Search and the ⋮ menu always stay. */
    const MIN_TITLE_WIDTH = 150; // avatar (~55px) + a readable name
    let fittingHeader = false;

    function fitHeader() {
        const header = document.querySelector("#main header");
        if (!header || fittingHeader) return;
        fittingHeader = true;
        try {
            header.querySelectorAll(".wg-hdr-hidden").forEach(function (el) { el.classList.remove("wg-hdr-hidden"); });
            if (!state.compact || header.childElementCount < 2) return;
            const titleBlock = header.firstElementChild;
            let actions = header.lastElementChild;
            while (actions && actions.childElementCount === 1) actions = actions.firstElementChild;
            if (!actions || actions === titleBlock) return;
            const items = Array.from(actions.children);
            for (let i = 0; i < items.length - 2; i++) {
                const crowded = titleBlock.getBoundingClientRect().width < MIN_TITLE_WIDTH
                    || header.scrollWidth > header.clientWidth + 1;
                if (!crowded) break;
                items[i].classList.add("wg-hdr-hidden");
            }
        } finally {
            fittingHeader = false;
        }
    }

    function updateDrawerState() {
        let open = false;
        if (paneRow) {
            const drawers = paneRow.querySelectorAll(":scope > .wg-drawer-pane");
            for (let i = 0; i < drawers.length && !open; i++) {
                const d = drawers[i];
                open = d.childElementCount > 0 && (d.textContent || "").trim().length > 0;
            }
        }
        root.classList.toggle("wg-drawer-open", open);
    }

    /* ---------------------------------------------------------------
     *  Compact navigation (chat list <-> conversation)
     * --------------------------------------------------------------- */
    function positionBackButton() {
        const header = document.querySelector("#main header");
        if (!header) return;
        const r = header.getBoundingClientRect();
        if (r.height <= 0) return;
        const top = Math.max(4, Math.round(r.top + (r.height - 36) / 2));
        root.style.setProperty("--wg-back-top", top + "px");
    }

    function openCompactChat() {
        state.chatOpen = true;
        root.classList.add("wg-chat-open");
        tagWhatsAppPanes();
        fitHeader();
        positionBackButton();
    }

    function closeCompactChat() {
        state.chatOpen = false;
        root.classList.remove("wg-chat-open");
        tagWhatsAppPanes();
    }

    /* Identify the open conversation, so switching chats (from the list, search,
     * a notification or a keyboard shortcut) always reveals it in compact mode. */
    let lastMainEl = null;
    let lastChatKey = null;

    function chatKey(main) {
        const title = main.querySelector("header span[title], header [dir='auto']");
        return title ? (title.getAttribute("title") || title.textContent || "") : "";
    }

    function trackConversation() {
        const main = document.getElementById("main");
        if (!main) {
            if (lastMainEl) closeCompactChat();
            lastMainEl = null;
            lastChatKey = null;
            return;
        }
        const key = chatKey(main);
        const changed = main !== lastMainEl || (key && key !== lastChatKey);
        lastMainEl = main;
        if (key) lastChatKey = key;
        if (changed && state.compact) openCompactChat();
    }

    /* Tag the login page by measurement: hashed class names change every release. */
    function tagLoginPage() {
        const wrapper = document.querySelector(".app-wrapper-web");
        if (!wrapper) return;
        wrapper.querySelectorAll(":scope > div *:not(.wg-squeeze)").forEach(function (el) {
            if (el.closest("svg")) return;
            const cs = window.getComputedStyle(el);
            if (parseFloat(cs.paddingLeft) >= 24 || parseFloat(cs.paddingRight) >= 24) {
                el.classList.add("wg-squeeze");
            }
        });
        const qr = document.querySelector('[data-testid="link-device-qr-code"]');
        const card = qr && qr.parentElement ? qr.parentElement.closest(".wg-squeeze") : null;
        if (card && !card.classList.contains("wg-card") && card.parentElement !== wrapper) {
            card.classList.add("wg-card");
        }
    }

    /* ---------------------------------------------------------------
     *  Dynamic glass for WhatsApp's design system (WDS).
     *  Surfaces are painted from custom properties with hashed names
     *  (e.g. --x1eyk6h3: #161717) that change with every release, so they
     *  are discovered at runtime: read the colours WhatsApp actually paints
     *  for its surfaces and bubbles, find every custom property resolving to
     *  one of them, and re-declare it translucent on the very same selectors
     *  (an !important declaration on the defining element wins).
     * --------------------------------------------------------------- */
    const DYN_STYLE_ID = "whatsglass-dynamic-glass";
    let dynSignature = "";
    let dynRules = [];   // [{ selector, name, rgb, role }]

    const colorProbe = (function () {
        let el = null;
        return function (value) {
            if (!el) {
                el = document.createElement("div");
                el.style.display = "none";
                (document.body || root).appendChild(el);
            }
            el.style.backgroundColor = "";
            el.style.backgroundColor = value;
            if (!el.style.backgroundColor) return null;
            const m = window.getComputedStyle(el).backgroundColor.match(/rgba?\(([^)]+)\)/);
            if (!m) return null;
            const parts = m[1].split(",").map(function (x) { return parseFloat(x); });
            if (parts.length === 4 && parts[3] < 0.99) return null;   // only solid colours
            return parts.slice(0, 3).join(", ");
        };
    })();

    function paintedRgb(el) {
        if (!el) return null;
        const m = window.getComputedStyle(el).backgroundColor.match(/rgba?\(([^)]+)\)/);
        if (!m) return null;
        const parts = m[1].split(",").map(function (x) { return parseFloat(x); });
        if (parts.length === 4 && parts[3] < 0.99) return null;
        return parts.slice(0, 3).join(", ");
    }

    function sampleSurfaceColours() {
        const roles = {};   // rgb -> role
        const body = window.getComputedStyle(document.body);
        function token(name, role) {
            const v = body.getPropertyValue(name).trim();
            const rgb = v ? colorProbe(v) : null;
            if (rgb && !roles[rgb]) roles[rgb] = role;
        }
        token("--WDS-systems-bubble-surface-outgoing", "outgoing");
        token("--WDS-systems-bubble-surface-incoming", "incoming");
        token("--WDS-systems-chat-surface-composer", "incoming");
        // Large painted containers: list, nav, panes, headers, intro, chat background
        const els = [document.getElementById("side"), document.getElementById("pane-side"),
                     document.querySelector(".wg-two-root"), document.querySelector(".wg-nav-pane"),
                     document.querySelector(".wg-main-pane"), document.getElementById("main")];
        document.querySelectorAll("#app header, #pane-side [role='row'], #side > *, .wg-main-pane *").forEach(function (e, i) {
            if (i < 400) els.push(e);
        });
        els.forEach(function (e) {
            if (!e) return;
            const r = e.getBoundingClientRect();
            if (r.width * r.height < 20000) return;
            const rgb = paintedRgb(e);
            // Only dark surfaces (glass forces WhatsApp's dark theme): never buttons or accents.
            if (rgb && !roles[rgb] && luminance(rgb) < 70) roles[rgb] = "surface";
        });
        token("--WDS-systems-chat-background-wallpaper", "surface");
        token("--WDS-surface-default", "surface");
        token("--WDS-surface-elevated-default", "surface");
        return roles;
    }

    function collectDynamicRules() {
        const existing = document.getElementById(DYN_STYLE_ID);
        if (existing) existing.disabled = true;   // measure WhatsApp's own colours
        const roles = sampleSurfaceColours();
        const rules = [];
        const appStyle = window.getComputedStyle(document.getElementById("app") || document.body);
        const resolved = {};
        function walk(list) {
            for (let i = 0; i < list.length; i++) {
                const r = list[i];
                if (r.cssRules && !r.style) { walk(r.cssRules); continue; }
                if (!r.style || !r.selectorText) continue;
                for (let j = 0; j < r.style.length; j++) {
                    const name = r.style[j];
                    if (name.indexOf("--") !== 0 || name.indexOf("--wg-") === 0 || /-RGB$/.test(name)) continue;
                    if (!(name in resolved)) {
                        const v = appStyle.getPropertyValue(name).trim() || r.style.getPropertyValue(name).trim();
                        resolved[name] = v && v.length < 40 && v.indexOf("gradient") < 0 ? colorProbe(v) : null;
                    }
                    const raw = r.style.getPropertyValue(name).trim();
                    const own = raw.indexOf("var(") === 0 ? resolved[name] : colorProbe(raw);
                    if (own && roles[own]) rules.push({ selector: r.selectorText, name: name, rgb: own, role: roles[own] });
                }
            }
        }
        for (let k = 0; k < document.styleSheets.length; k++) {
            let list;
            try { list = document.styleSheets[k].cssRules; } catch (e) { continue; }
            if (list) walk(list);
        }
        if (existing) existing.disabled = false;
        return rules;
    }

    function luminance(rgb) {
        const c = rgb.split(",").map(function (x) { return parseFloat(x); });
        return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2];
    }

    function renderDynamicGlass() {
        let el = document.getElementById(DYN_STYLE_ID);
        const want = state.glass && state.loggedIn;
        if (!want) {
            if (el) el.remove();
            return;
        }
        const o = Math.max(0, Math.min(1, state.opacity));
        const bubble = Math.min(0.98, 0.5 + o * 0.5);
        // Darker surfaces get less tint than lighter (elevated) ones, as in the
        // original design: depth survives while everything turns to glass.
        const lums = dynRules.filter(function (r) { return r.role === "surface"; }).map(function (r) { return luminance(r.rgb); });
        const minL = lums.length ? Math.min.apply(null, lums) : 0;
        const maxL = lums.length ? Math.max.apply(null, lums) : 1;
        const bySelector = {};
        dynRules.forEach(function (r) {
            let a;
            if (r.role === "outgoing") a = bubble;
            else if (r.role === "incoming") a = bubble - 0.02;
            else {
                const t = maxL > minL ? (luminance(r.rgb) - minL) / (maxL - minL) : 0.5;
                a = o <= 0.68 ? o * (0.55 + 0.25 * t) : (0.68 * (0.55 + 0.25 * t)) + (o - 0.68) / 0.32 * (1 - 0.68 * (0.55 + 0.25 * t));
            }
            a = Math.max(0, Math.min(1, a));
            (bySelector[r.selector] = bySelector[r.selector] || []).push(r.name + ": rgba(" + r.rgb + ", " + a.toFixed(3) + ") !important;");
        });
        let css = "";
        Object.keys(bySelector).forEach(function (sel) { css += sel + " { " + bySelector[sel].join(" ") + " }\n"; });
        if (!el) {
            el = document.createElement("style");
            el.id = DYN_STYLE_ID;
            (document.head || root).appendChild(el);
        }
        if (el.textContent !== css) el.textContent = css;
    }

    function updateDynamicGlass(force) {
        if (!(state.glass && state.loggedIn)) { renderDynamicGlass(); return; }
        // WhatsApp lazy-loads CSS and swaps theme classes: rescan when either changes.
        const sig = document.styleSheets.length + "|" + document.body.className + "|" + (document.getElementById("app") || {}).className;
        if (force || sig !== dynSignature || !dynRules.length) {
            dynSignature = sig;
            dynRules = collectDynamicRules();
        }
        renderDynamicGlass();
    }

    function detectLoginState() {
        const hasChats = !!document.getElementById("pane-side") || !!document.getElementById("side");
        state.loggedIn = hasChats;
        root.classList.toggle("wg-logged-in", hasChats);
        root.classList.toggle("wg-login-page", !hasChats);
    }

    function enforceDarkModeForGlass() {
        if (state.glass && state.loggedIn && document.body && !document.body.classList.contains("dark")) {
            document.body.classList.add("dark");
        }
    }

    let scrolledQrOnce = false;
    function centerQrIfPresent() {
        if (state.loggedIn || scrolledQrOnce) return;
        const qr = document.querySelector('[data-testid="link-device-qr-code"], [data-ref] canvas, canvas[aria-label]');
        if (qr) {
            scrolledQrOnce = true;
            try {
                qr.scrollIntoView({ behavior: "instant", block: "center", inline: "center" });
            } catch (e) {}
        }
    }

    function refresh() {
        ensureStyle();
        ensureBackButton();
        detectLoginState();
        detectDirection();
        enforceDarkModeForGlass();
        centerQrIfPresent();

        if (!state.loggedIn) {
            clearPaneTags();
            tagLoginPage();
            renderDynamicGlass();
            return;
        }
        tagWhatsAppPanes();
        updateDynamicGlass(false);
        updateOverlayState();
        trackConversation();
        if (state.compact && state.chatOpen) {
            fitHeader();
            positionBackButton();
        }
    }

    function syncClasses() {
        root.classList.toggle("wg-glass", !!state.glass);
        root.classList.toggle("wg-privacy", !!state.privacy);
        root.classList.toggle("wg-compact", !!state.compact);
        // Panel colours are alpha * k (k = 0.45..0.75). Above the 0.68 default the
        // curve is stretched so 0% transparency really reaches (near) solid panels,
        // while the default look stays exactly the same.
        const o = Math.max(0, Math.min(1, state.opacity));
        const bgAlpha = o <= 0.68 ? o : 0.68 + (o - 0.68) * (1.5 - 0.68) / (1 - 0.68);
        root.style.setProperty("--wg-bg-alpha", String(bgAlpha));
        // Bubbles: 0.5 at fully transparent content, ~1 at opaque (0.84 at the 0.68 default).
        root.style.setProperty("--wg-bubble-alpha", String(Math.min(0.98, 0.5 + o * 0.5)));
        if (!state.compact) {
            state.chatOpen = false;
            root.classList.remove("wg-chat-open");
            fitHeader();
        } else if (document.getElementById("main") && state.chatOpen) {
            root.classList.add("wg-chat-open");
        }
        refresh();
    }

    /* Fallback for clicks on the chat that is already open in the background. */
    document.addEventListener("click", function (ev) {
        if (!state.loggedIn || !state.compact || state.chatOpen) return;
        const paneSide = document.getElementById("pane-side");
        if (paneSide && paneSide.contains(ev.target)) {
            setTimeout(function () {
                if (document.getElementById("main")) openCompactChat();
            }, 120);
        }
    }, true);

    function canGoBack() {
        return state.loggedIn && state.compact && state.chatOpen
            && !root.classList.contains("wg-drawer-open");
    }

    document.addEventListener("keydown", function (ev) {
        if (ev.key !== "Escape" || !canGoBack() || ev.defaultPrevented) return;
        // Leave Escape to WhatsApp while a menu, dialog or popup is open.
        if (document.querySelector("[role='dialog'], [role='menu'], [role='application'] [data-animate-dropdown]")) return;
        const active = document.activeElement;
        const isTyping = active && (active.isContentEditable || active.tagName === "INPUT" || active.tagName === "TEXTAREA");
        if (!isTyping || (active.textContent || active.value || "").trim() === "") {
            closeCompactChat();
        }
    });

    // Mouse "back" side button
    document.addEventListener("mouseup", function (ev) {
        if (ev.button === 3 && canGoBack()) {
            ev.preventDefault();
            closeCompactChat();
        }
    }, true);

    // Sizes change when the widget is expanded or resized: re-measure the panes.
    window.addEventListener("resize", function () {
        paneSignature = "";
        if (state.loggedIn) tagWhatsAppPanes();
        if (state.compact && state.chatOpen) {
            fitHeader();
            positionBackButton();
        }
    });

    // Debounced with a timer rather than requestAnimationFrame: rAF is paused
    // while the widget is collapsed, and state must still follow the DOM.
    let refreshTimer = 0;
    const observer = new MutationObserver(function () {
        if (refreshTimer) return;
        refreshTimer = setTimeout(function () {
            refreshTimer = 0;
            refresh();
        }, 60);
    });

    function startObserver() {
        if (document.body) {
            syncClasses();
            observer.observe(document.body, { childList: true, subtree: true });
        } else {
            setTimeout(startObserver, 150);
        }
    }

    /* ---------------------------------------------------------------
     *  Quick reply from a desktop notification.
     *  The caller has already "clicked" the web notification, which makes
     *  WhatsApp open that chat. We only type and send once the open chat's
     *  title matches the notification title, so a reply can never land in
     *  the wrong conversation. Result is left in lastReplyStatus.
     * --------------------------------------------------------------- */
    function sendReply(expectedTitle, text) {
        const want = String(expectedTitle || "").trim();
        const api = window.__whatsGlass;
        api.lastReplyStatus = "pending";
        const deadline = Date.now() + 6000;

        function attempt() {
            const main = document.getElementById("main");
            const key = main ? chatKey(main).trim() : "";
            if (!main || !want || key !== want) {
                if (Date.now() < deadline) { setTimeout(attempt, 150); return; }
                api.lastReplyStatus = "chat-mismatch";
                return;
            }
            const box = main.querySelector("footer [contenteditable='true']");
            if (!box) { api.lastReplyStatus = "no-composer"; return; }
            box.focus();
            document.execCommand("insertText", false, String(text));
            setTimeout(function () {
                const sendIcon = main.querySelector("footer [data-icon*='send']");
                const sendBtn = sendIcon ? (sendIcon.closest("button, [role='button']") || sendIcon) : null;
                if (sendBtn) {
                    sendBtn.click();
                } else {
                    box.dispatchEvent(new KeyboardEvent("keydown", { key: "Enter", code: "Enter", keyCode: 13, which: 13, bubbles: true }));
                }
                setTimeout(function () {
                    api.lastReplyStatus = (box.textContent || "").trim() === "" ? "sent" : "not-sent";
                }, 400);
            }, 120);
        }
        attempt();
        return "pending";
    }

    window.__whatsGlass = {
        lastReplyStatus: "",
        sendReply: sendReply,
        apply: function (cfg) {
            const wasCompact = state.compact;
            if (cfg && typeof cfg.glass === "boolean") state.glass = cfg.glass;
            if (cfg && typeof cfg.opacity === "number") state.opacity = cfg.opacity;
            if (cfg && typeof cfg.privacy === "boolean") state.privacy = cfg.privacy;
            if (cfg && typeof cfg.compact === "boolean") state.compact = cfg.compact;
            if (cfg && typeof cfg.lang === "string") state.lang = cfg.lang;
            // Narrowing the widget while a chat is open keeps that chat on screen.
            if (!wasCompact && state.compact && document.getElementById("main")) state.chatOpen = true;
            syncClasses();
        },
        backToChats: closeCompactChat
    };

    startObserver();
})();
