(function () {
    if (window.__whatsGlass) {
        return;
    }

    const STYLE_ID = "whatsglass-injected-style";
    const BACK_BTN_ID = "whatsglass-back-btn";

    const state = {
        glass: true,
        opacity: 0.72,
        privacy: false,
        compact: false,
        chatOpen: false,
        loggedIn: false
    };

    const CSS = `
        /* Slim translucent scrollbars */
        ::-webkit-scrollbar {
            width: 5px !important;
            height: 5px !important;
        }
        ::-webkit-scrollbar-track {
            background: transparent !important;
        }
        ::-webkit-scrollbar-thumb {
            background: rgba(255, 255, 255, 0.22) !important;
            border-radius: 999px !important;
        }
        ::-webkit-scrollbar-thumb:hover {
            background: rgba(255, 255, 255, 0.38) !important;
        }

        /* =========================================================
         *  QR CODE LOGIN PAGE (Always centered, crisp & scannable)
         * ========================================================= */
        html.wg-login-page,
        html.wg-login-page body {
            overflow-y: auto !important;
            overflow-x: auto !important;
        }

        html.wg-login-page.wg-glass,
        html.wg-login-page.wg-glass body,
        html.wg-login-page.wg-glass #app,
        html.wg-login-page.wg-glass .landing-wrapper {
            background: transparent !important;
            background-color: transparent !important;
            color: #eef2ff !important;
        }

        html.wg-login-page .landing-wrapper::before {
            display: none !important;
        }

        html.wg-login-page .landing-window {
            width: 100% !important;
            max-width: 100% !important;
            min-width: 0 !important;
            margin: 0 !important;
            padding: 16px !important;
            box-sizing: border-box !important;
            box-shadow: none !important;
            background: rgba(16, 22, 38, 0.55) !important;
            border-radius: 14px !important;
        }

        html.wg-login-page .landing-main > div {
            display: flex !important;
            flex-wrap: wrap !important;
            flex-direction: column-reverse !important;
            align-items: center !important;
            justify-content: center !important;
            gap: 18px !important;
            width: 100% !important;
            min-width: 0 !important;
        }

        html.wg-login-page [data-ref],
        html.wg-login-page canvas {
            background-color: #ffffff !important;
            border-radius: 14px !important;
            box-shadow: 0 8px 28px rgba(0, 0, 0, 0.38) !important;
            max-width: 100% !important;
        }
        html.wg-login-page [data-ref] {
            padding: 14px !important;
        }

        /* =========================================================
         *  FROSTED GLASS MODE (Logged-in WhatsApp UI - Safe CSS vars only)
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
            --incoming-background: rgba(28, 36, 56, 0.82) !important;
            --incoming-background-deeper: rgba(22, 29, 46, 0.88) !important;
            --outgoing-background: rgba(16, 98, 72, 0.84) !important;
            --outgoing-background-deeper: rgba(13, 82, 60, 0.88) !important;
            --system-message-background: rgba(20, 27, 45, 0.78) !important;
            --dropdown-background: rgba(20, 26, 44, 0.96) !important;
            --modal-backdrop: rgba(8, 12, 22, 0.65) !important;
            --modal-background: rgba(20, 26, 44, 0.96) !important;
        }

        html.wg-logged-in.wg-glass [data-asset-chat-background-dark],
        html.wg-logged-in.wg-glass [data-asset-chat-background-light] {
            opacity: 0.08 !important;
        }

        /* =========================================================
         *  SMART SINGLE-COLUMN COMPACT MODE (Surgical pane classes only)
         * ========================================================= */
        html.wg-logged-in.wg-compact .wg-two-root {
            min-width: 0 !important;
            width: 100% !important;
            max-width: 100% !important;
        }

        html.wg-logged-in.wg-compact:not(.wg-chat-open) .wg-right-pane {
            display: none !important;
        }

        html.wg-logged-in.wg-compact:not(.wg-chat-open) .wg-side-pane {
            flex: 1 1 auto !important;
            width: auto !important;
            max-width: 100% !important;
            min-width: 0 !important;
        }

        html.wg-logged-in.wg-compact.wg-chat-open .wg-side-pane,
        html.wg-logged-in.wg-compact.wg-chat-open .wg-nav-pane {
            display: none !important;
        }

        html.wg-logged-in.wg-compact.wg-chat-open .wg-right-pane {
            flex: 1 1 100% !important;
            width: 100% !important;
            max-width: 100% !important;
            min-width: 0 !important;
        }

        /* Floating Back Button in Compact Chat View */
        #${BACK_BTN_ID} {
            position: fixed;
            top: 10px;
            left: 10px;
            z-index: 99999;
            display: none;
            align-items: center;
            justify-content: center;
            gap: 5px;
            height: 32px;
            padding: 0 12px;
            border-radius: 999px;
            border: 1px solid rgba(255, 255, 255, 0.22);
            background: rgba(16, 24, 42, 0.86);
            color: #ffffff;
            font-family: system-ui, -apple-system, sans-serif;
            font-size: 13px;
            font-weight: 600;
            cursor: pointer;
            box-shadow: 0 4px 16px rgba(0, 0, 0, 0.35);
            transition: transform 0.14s ease, background 0.14s ease;
        }
        #${BACK_BTN_ID}:hover {
            background: rgba(34, 197, 94, 0.88);
            transform: scale(1.03);
        }
        html.wg-logged-in.wg-compact.wg-chat-open #${BACK_BTN_ID} {
            display: inline-flex;
        }
        html.wg-logged-in.wg-compact.wg-chat-open #main header {
            padding-left: 86px !important;
        }

        /* =========================================================
         *  PRIVACY BLUR MODE
         * ========================================================= */
        html.wg-logged-in.wg-privacy #pane-side [role="listitem"] span[title],
        html.wg-logged-in.wg-privacy #pane-side [role="row"] span[title],
        html.wg-logged-in.wg-privacy #pane-side [role="listitem"] img,
        html.wg-logged-in.wg-privacy #pane-side [role="row"] img,
        html.wg-logged-in.wg-privacy #main header span[title],
        html.wg-logged-in.wg-privacy #main header img,
        html.wg-logged-in.wg-privacy #main .message-in,
        html.wg-logged-in.wg-privacy #main .message-out,
        html.wg-logged-in.wg-privacy [data-testid="msg-container"],
        html.wg-logged-in.wg-privacy [data-testid="cell-frame-container"] {
            filter: blur(7px) !important;
            transition: filter 0.18s ease !important;
        }

        html.wg-logged-in.wg-privacy #pane-side [role="listitem"]:hover span[title],
        html.wg-logged-in.wg-privacy #pane-side [role="row"]:hover span[title],
        html.wg-logged-in.wg-privacy #pane-side [role="listitem"]:hover img,
        html.wg-logged-in.wg-privacy #pane-side [role="row"]:hover img,
        html.wg-logged-in.wg-privacy #main header:hover span[title],
        html.wg-logged-in.wg-privacy #main header:hover img,
        html.wg-logged-in.wg-privacy #main .message-in:hover,
        html.wg-logged-in.wg-privacy #main .message-out:hover,
        html.wg-logged-in.wg-privacy [data-testid="msg-container"]:hover,
        html.wg-logged-in.wg-privacy [data-testid="cell-frame-container"]:hover {
            filter: blur(0px) !important;
        }
    `;

    function ensureStyle() {
        let el = document.getElementById(STYLE_ID);
        if (!el) {
            el = document.createElement("style");
            el.id = STYLE_ID;
            el.textContent = CSS;
            (document.head || document.documentElement).appendChild(el);
        }
    }

    function ensureBackButton() {
        let btn = document.getElementById(BACK_BTN_ID);
        if (!btn && document.body) {
            btn = document.createElement("button");
            btn.id = BACK_BTN_ID;
            btn.type = "button";
            btn.title = "Back to Chats (Esc)";
            btn.innerHTML = "&#8592; Chats";
            btn.addEventListener("click", function (e) {
                e.stopPropagation();
                closeCompactChat();
            });
            document.body.appendChild(btn);
        }
    }

    function clearPaneTags() {
        document.querySelectorAll(".wg-two-root,.wg-side-pane,.wg-right-pane,.wg-nav-pane").forEach(function (el) {
            el.classList.remove("wg-two-root", "wg-side-pane", "wg-right-pane", "wg-nav-pane");
        });
    }

    function tagWhatsAppPanes(force) {
        const side = document.getElementById("side");
        if (!side) {
            clearPaneTags();
            return;
        }
        if (!force && document.querySelector(".wg-two-root") && document.querySelector(".wg-side-pane")) {
            return;
        }
        clearPaneTags();

        // Walk up from #side to find the horizontal multi-pane flex row holding #side & right pane
        let sideColumn = side;
        let row = side.parentElement;
        while (row && row !== document.body) {
            const style = window.getComputedStyle(row);
            const children = Array.from(row.children).filter(function (c) {
                const r = c.getBoundingClientRect();
                return r.width > 0 && r.height > 100;
            });
            if ((style.display === "flex" || row.classList.contains("two")) && children.length >= 2) {
                break;
            }
            sideColumn = row;
            row = row.parentElement;
        }

        if (!row || row === document.body) return;

        row.classList.add("wg-two-root");
        sideColumn.classList.add("wg-side-pane");

        Array.from(row.children).forEach(function (child) {
            if (child === sideColumn) return;
            const r = child.getBoundingClientRect();
            if (r.height < 100) return;
            if (r.width <= 90 && !child.querySelector("#main")) {
                child.classList.add("wg-nav-pane");
            } else {
                child.classList.add("wg-right-pane");
            }
        });
    }

    function openCompactChat() {
        state.chatOpen = true;
        document.documentElement.classList.add("wg-chat-open");
        tagWhatsAppPanes();
    }

    function closeCompactChat() {
        state.chatOpen = false;
        document.documentElement.classList.remove("wg-chat-open");
        tagWhatsAppPanes();
    }

    function detectLoginState() {
        const hasChats = !!document.getElementById("pane-side") || !!document.getElementById("side");
        state.loggedIn = hasChats;
        const root = document.documentElement;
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
        const qr = document.querySelector("[data-ref] canvas, canvas[aria-label]");
        if (qr) {
            scrolledQrOnce = true;
            try {
                qr.scrollIntoView({ behavior: "instant", block: "center", inline: "center" });
            } catch (e) {}
        }
    }

    function syncClasses() {
        ensureStyle();
        ensureBackButton();
        detectLoginState();

        const root = document.documentElement;
        root.classList.toggle("wg-glass", !!state.glass);
        root.classList.toggle("wg-privacy", !!state.privacy);
        root.classList.toggle("wg-compact", !!state.compact);
        root.style.setProperty("--wg-bg-alpha", String(state.opacity));
        enforceDarkModeForGlass();
        centerQrIfPresent();

        if (!state.loggedIn) {
            clearPaneTags();
        } else {
            tagWhatsAppPanes();
            const hasMain = !!document.getElementById("main");
            if (state.compact && hasMain && state.chatOpen) {
                root.classList.add("wg-chat-open");
            } else if (!hasMain) {
                state.chatOpen = false;
                root.classList.remove("wg-chat-open");
            }
        }
    }

    document.addEventListener("click", function (ev) {
        if (!state.loggedIn || !state.compact) return;
        const paneSide = document.getElementById("pane-side");
        if (paneSide && paneSide.contains(ev.target)) {
            setTimeout(function () {
                if (document.getElementById("main")) {
                    openCompactChat();
                }
            }, 90);
        }
    }, true);

    document.addEventListener("keydown", function (ev) {
        if (ev.key === "Escape" && state.loggedIn && state.compact && state.chatOpen) {
            const active = document.activeElement;
            const isTyping = active && (active.isContentEditable || active.tagName === "INPUT" || active.tagName === "TEXTAREA");
            if (!isTyping || (active.textContent || "").trim() === "") {
                closeCompactChat();
            }
        }
    });

    let lastHadMain = false;
    let rafScheduled = false;
    const observer = new MutationObserver(function () {
        if (rafScheduled) return;
        rafScheduled = true;
        requestAnimationFrame(function () {
            rafScheduled = false;
            ensureStyle();
            ensureBackButton();
            detectLoginState();
            enforceDarkModeForGlass();
            centerQrIfPresent();

            if (state.loggedIn) {
                tagWhatsAppPanes();
                const hasMain = !!document.getElementById("main");
                if (state.compact && hasMain && !lastHadMain) {
                    openCompactChat();
                } else if (!hasMain && lastHadMain) {
                    closeCompactChat();
                }
                lastHadMain = hasMain;
            }
        });
    });

    function startObserver() {
        if (document.body) {
            syncClasses();
            observer.observe(document.body, { childList: true, subtree: true });
        } else {
            setTimeout(startObserver, 150);
        }
    }

    window.__whatsGlass = {
        apply: function (cfg) {
            if (cfg && typeof cfg.glass === "boolean") state.glass = cfg.glass;
            if (cfg && typeof cfg.opacity === "number") state.opacity = cfg.opacity;
            if (cfg && typeof cfg.privacy === "boolean") state.privacy = cfg.privacy;
            if (cfg && typeof cfg.compact === "boolean") state.compact = cfg.compact;
            syncClasses();
        },
        backToChats: closeCompactChat
    };

    startObserver();
})();
