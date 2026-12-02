(() => {
  const i18n = {
    en: {
      nav_features: "Features",
      nav_cli: "Live Activity",
      nav_install: "Install",
      nav_faq: "FAQ",
      nav_download: "Download",
      hero_badge: "100% Native Swift 6 · 0.0% Idle CPU · MIT Open Source",
      hero_title: 'Turn your MacBook notch into a <span class="gradient-text">living control island.</span>',
      hero_sub: "Zero focus stealing, zero network telemetry, zero background polling. Hover your notch for studio-grade media, Pomodoro, AirDrop shelf, camera mirror, quick tools, smart clipboard, and calendar.",
      cta_download: "Download v1.1.1 for macOS",
      cta_try: "Try Interactive Notch",
      cta_source: "View Source",
      cta_star: "Star on GitHub ★",
      hero_meta: "macOS 14.0+ (Sonoma / Sequoia) · MacBook Air & Pro Notched Displays · Free Forever",
      mb_file: "File",
      mb_edit: "Edit",
      mb_view: "View",
      mb_tab: "Tab",
      mb_window: "Window",
      mb_help: "Help",
      stage_hint: "Hover notch to expand · Hover Tab/Window in Chrome's menu bar to test auto-retract",
      ctrl_expand: "Expand Notch",
      ctrl_collapse: "Collapse Notch",
      ctrl_retract: "Test Auto-Retract",
      ctrl_live: "Live Activity Demo",
      sim_send_2: "Send 2 items",
      sim_send_0: "Drop to share",
      sim_2_staged: "2 staged",
      sim_0_staged: "0 staged",
      sim_clear: "Clear",
      sim_restore: "Restore",
      sim_shelf_empty: "Shelf cleared — drop files or restore demo items.",
      sim_nobg: "No BG",
      sim_plus5: "+5m",
      sim_f_break: "Short Break",
      sim_f_sprint: "Quick Sprint",
      sim_f_deep: "Deep Focus",
      sim_5m: "5m",
      sim_10m: "10m",
      sim_15m: "15m",
      sim_25m: "25m",
      sim_30m: "30m",
      sim_45m: "45m",
      sim_1h: "1 hour",
      sim_2h: "2 hours",
      sim_4h: "4 hours",
      sim_indef: "Indefinite",
      sim_keep_awake: "Keep Awake",
      sim_choose_dur: "Choose duration",
      sim_dark_mode: "Dark Mode",
      sim_light_mode: "Light Mode",
      sim_toggle_app: "Toggle appearance",
      sim_screenshot: "Screenshot",
      sim_select_copy: "Select area & copy",
      sim_lock: "Lock Screen",
      sim_lock_now: "Lock immediately",
      sim_awake_title: "Keep Awake Duration",
      sim_stop: "Stop",
      sim_back: "Back",
      sim_clip_title: "Smart Clipboard (RAM)",
      sim_text_lbl: "Text",
      sim_meeting: "Product & Design Sync",
      sim_in_14m: "14m · Google Meet",
      sim_join: "Join",
      p_cpu_t: "Idle CPU Usage",
      p_cpu_d: "Zero background polling timers. Strictly event-driven notifications & on-demand queries.",
      p_cam_t: "Instant Camera Teardown",
      p_cam_d: "Front camera activates strictly on the Mirror tab and turns off its hardware LED immediately on close.",
      p_local_t: "Offline & Private",
      p_local_d: "Zero network calls, zero telemetry, in-RAM clipboard, and on-device Apple Vision & CoreImage.",
      p_lang_t: "Native Bilingual",
      p_lang_d: "Follows macOS language automatically or switches live between English and Turkish without restarting.",
      feat_kicker: "CRAFTED MODULES",
      feat_title: "One cohesive studio design across every module.",
      feat_sub: "Enable only the tabs you use — disabled modules consume 0% resources, and active tabs balance symmetrically across both wings of your hardware notch.",
      f1_tag: "MEDIA & LIQUID PHYSICS",
      f1_title: "Studio Media Player with C1-Continuous Elasticity",
      f1_desc: "Large 118×118 squircle artwork, source badge for Spotify & Apple Music, 5-bar living waveform, interactive scrubber, and cursor-reactive liquid corner stretch with 100% stationary inner controls.",
      f2_tag: "DEEP WORK",
      f2_title: "Zero-Polling Pomodoro & Focus",
      f2_desc: "Bold tabular countdown, glowing progress line, and a 4-preset rail (5m, 15m, 25m, 45m) powered by a single completion wake-up.",
      f3_tag: "SYSTEM ACTIONS",
      f3_title: "Quick Tools & Timed Keep Awake",
      f3_desc: "Native IOKit Keep Awake (5m to Indefinite), Dark/Light Mode toggle, interactive Screenshot to Clipboard, and instant Lock Screen.",
      f4_tag: "ON-DEVICE SMART",
      f4_title: "In-RAM Smart Clipboard Gallery",
      f4_desc: "Reads pasteboard only on expand. Live #Hex color swatches with RGB copy, 1-tap CoreImage QR codes for URLs, and captured screenshots ready for AirDrop.",
      f5_tag: "SCHEDULE & IPC",
      f5_title: "Editorial Calendar & 1-Tap Join",
      f5_desc: "Date pillar with 3-day strip, EventKit meeting cards with instant Zoom / Google Meet / Teams Join buttons, pinned Shortcuts, and Live Activities.",
      f6_tag: "SMART UX & ONBOARDING",
      f6_title: "Menu Bar Auto-Retract & Upfront Permission Walkthrough",
      f6_desc: "Moving your cursor into Chrome's or Xcode's menu bar immediately retracts the ambient pill flush into the physical notch (0 pt overlap). Plus, a clean 3-step first-launch walkthrough sets up optional permissions transparently.",
      cli_kicker: "FOR DEVELOPERS & AI AGENTS",
      cli_title: "Push Live Activities from any terminal or agent.",
      cli_desc: "Powered by macOS DistributedNotificationCenter — zero open TCP ports, zero daemons. Track Xcode/Swift builds, Docker tasks, or local AI workflows right inside your notch.",
      cli_sim_btn: "Run in Hero Simulator ↑",
      copy_btn: "Copy",
      copied_btn: "Copied ✓",
      inst_kicker: "GET STARTED IN 30 SECONDS",
      inst_title: "Download prebuilt or compile with Swift 6.",
      inst_sub: "Building from source needs only Apple Command Line Tools — no Xcode required.",
      inst_opt1_t: "Prebuilt macOS Release",
      inst_opt1_d: "Download the latest Apple Silicon package, unzip, drag NotchFlow.app to /Applications, and open.",
      inst_opt2_t: "Build From Source",
      faq_kicker: "FAQ",
      faq_title: "Frequently asked questions",
      q1: "Does NotchFlow drain battery or run background timers?",
      a1: "No. When collapsed, NotchFlow runs at 0.0% idle CPU. Media, battery, calendar, and Live Activity updates are strictly event-driven, clipboard reads happen only on expand, and the camera stops its hardware LED the instant you close or switch tabs.",
      q2: "Does it work on external monitors without a notch?",
      a2: "NotchFlow is engineered specifically for the built-in notched MacBook display (safeAreaInsets.top > 0). When you use external-only displays, it automatically hides and goes to sleep without leaving floating artifacts behind.",
      q3: "Does it cover Chrome or Xcode menu bar items?",
      a3: "No. Whenever your pointer enters the menu bar flanking the physical notch, NotchFlow's ambient pill instantaneously retracts flush into the hardware notch (0 pt overlap) so every menu item stays readable and clickable.",
      q4: "Why does macOS Gatekeeper show a warning on first launch?",
      a4: "NotchFlow is a free, MIT-licensed open-source project signed ad-hoc without a paid Apple Developer ID. Right-click NotchFlow.app → Open on first launch, or allow it under System Settings → Privacy & Security.",
      bottom_title: "Reclaim your MacBook notch.",
      bottom_sub: "Free, 100% native Swift, zero telemetry, MIT open source.",
      footer_copy: "MIT License · Built with Swift 6 by Kubilay Türe",
      footer_rel: "Releases",
      footer_sec: "Privacy"
    },
    tr: {
      nav_features: "Özellikler",
      nav_cli: "Canlı İşlem",
      nav_install: "Kurulum",
      nav_faq: "SSS",
      nav_download: "İndir",
      hero_badge: "%100 Native Swift 6 · %0.0 Boşta CPU · MIT Açık Kaynak",
      hero_title: 'MacBook çentiğini <span class="gradient-text">canlı bir kontrol adasına</span> dönüştür.',
      hero_sub: "Sıfır odak kaybı, sıfır ağ telemetrisi, sıfır arka plan polling. Çentiğin üzerine gelerek stüdyo medya oynatıcı, Pomodoro, AirDrop rafı, kamera aynası, hızlı araçlar, akıllı pano ve takvime anında ulaş.",
      cta_download: "macOS için v1.1.1 İndir",
      cta_try: "Çentiği Canlı Dene",
      cta_source: "Kaynak Kodu",
      cta_star: "GitHub'da Yıldızla ★",
      hero_meta: "macOS 14.0+ (Sonoma / Sequoia) · Çentikli MacBook Air & Pro · Tamamen Ücretsiz",
      mb_file: "Dosya",
      mb_edit: "Düzenle",
      mb_view: "Görünüm",
      mb_tab: "Sekme",
      mb_window: "Pencere",
      mb_help: "Yardım",
      stage_hint: "Açmak için çentiğin üzerine gel · Otomatik çekilme için Sekme/Pencere üzerine gel",
      ctrl_expand: "Çentiği Aç",
      ctrl_collapse: "Çentiği Kapat",
      ctrl_retract: "Otomatik Çekilmeyi Dene",
      ctrl_live: "Canlı İşlem Testi",
      sim_send_2: "2 öğeyi gönder",
      sim_send_0: "Bırak & paylaş",
      sim_2_staged: "2 dosya hazır",
      sim_0_staged: "0 dosya",
      sim_clear: "Temizle",
      sim_restore: "Geri Yükle",
      sim_shelf_empty: "Raf temizlendi — dosya bırakabilir veya demo dosyaları geri yükleyebilirsin.",
      sim_nobg: "BG Sil",
      sim_plus5: "+5 dk",
      sim_f_break: "Kısa Mola",
      sim_f_sprint: "Hızlı Odak",
      sim_f_deep: "Derin Odak",
      sim_5m: "5 dk",
      sim_10m: "10 dk",
      sim_15m: "15 dk",
      sim_25m: "25 dk",
      sim_30m: "30 dk",
      sim_45m: "45 dk",
      sim_1h: "1 saat",
      sim_2h: "2 saat",
      sim_4h: "4 saat",
      sim_indef: "Sınırsız",
      sim_keep_awake: "Uyanık Tut",
      sim_choose_dur: "Süre seç",
      sim_dark_mode: "Koyu Tema",
      sim_light_mode: "Açık Tema",
      sim_toggle_app: "Görünümü değiştir",
      sim_screenshot: "Ekran Görüntüsü",
      sim_select_copy: "Alan seç & panoya kopyala",
      sim_lock: "Ekranı Kilitle",
      sim_lock_now: "Anında kilitle",
      sim_awake_title: "Uyanık Tut Süresi",
      sim_stop: "Kapat",
      sim_back: "Geri",
      sim_clip_title: "Akıllı Pano (RAM)",
      sim_text_lbl: "Metin",
      sim_meeting: "Ürün & Tasarım Senkronizasyonu",
      sim_in_14m: "14 dk · Google Meet",
      sim_join: "Katıl",
      p_cpu_t: "Boşta CPU Kullanımı",
      p_cpu_d: "Arka planda çalışan tek bir polling timer yok. Tamamen olay güdümlü (event-driven) mimari.",
      p_cam_t: "Anında Kamera Kapanışı",
      p_cam_d: "Ön kamera yalnızca Ayna sekmesi açıkken çalışır; çentik kapanınca yeşil LED anında söner.",
      p_local_t: "Çevrimdışı & Gizli",
      p_local_d: "Sıfır ağ isteği, sıfır analitik, RAM içi pano ve cihaz içi Apple Vision & CoreImage işleme.",
      p_lang_t: "Çift Dil (TR | EN)",
      p_lang_d: "macOS dilini otomatik izler veya yeniden başlatmadan anında Türkçe / English geçişi yapar.",
      feat_kicker: "ÖZENLİ MODÜLLER",
      feat_title: "Her modülde tek bir bütüncül stüdyo tasarımı.",
      feat_sub: "Yalnızca kullandığın sekmeleri aç — kapalı modüller %0 kaynak tüketir, aktif ikonlar çentiğin soluna ve sağına simetrik dağılır.",
      f1_tag: "MEDYA & SIVI FİZİĞİ",
      f1_title: "C1-Sürekli Elastik Stüdyo Medya Oynatıcı",
      f1_desc: "118×118 büyük squircle albüm kapağı, Spotify & Apple Music rozeti, canlı 5 çubuklu dalga formu, etkileşimli zaman çubuğu ve içeriği oynatmayan imleç tepkili sıvı uzama.",
      f2_tag: "DERİN ODAK",
      f2_title: "Sıfır Polling Pomodoro & Odak",
      f2_desc: "Kalın tabular geri sayım, parlayan ilerleme çizgisi ve tek atımlık bitiş bildirimiyle çalışan 4'lü ön ayar sütunu (5, 15, 25, 45 dk).",
      f3_tag: "SİSTEM ARAÇLARI",
      f3_title: "Hızlı Araçlar & Süreli Uyanık Tut",
      f3_desc: "Yerel IOKit Uyanık Tut (5 dk – Sınırsız), Koyu/Açık Tema geçişi, alan seçerek panoya Ekran Görüntüsü ve anında Ekranı Kilitle.",
      f4_tag: "CİHAZ İÇİ AKILLI",
      f4_title: "RAM İçi Akıllı Pano Galerisi",
      f4_desc: "Panoyu yalnızca çentik açıldığında okur. #Hex renk önizleme & RGB kopyalama, URL için cihaz içi QR kod ve ekran görüntülerini tek tıkla Rafa gönderme.",
      f5_tag: "TAKVİM & CANLI İŞLEM",
      f5_title: "Editoryal Takvim & Tek Tıkla Katıl",
      f5_desc: "3 günlük tarih şeridi, Zoom / Google Meet / Teams için tek tıkla Katıl butonlu EventKit toplantı kartları, sabitlenen Kestirmeler ve Live Activity.",
      f6_tag: "AKILLI UX & KURULUM",
      f6_title: "Menü Bar Otomatik Çekilme & İzin Rehberi",
      f6_desc: "İmleç Chrome veya Xcode menü barına yaklaşınca mini gösterge 0 pt taşmayla fiziksel çentiğe çekilir. 3 adımlı ilk açılış rehberi tüm izinleri şeffaf biçimde kurar.",
      cli_kicker: "GELİŞTİRİCİLER & AI AJANLAR İÇİN",
      cli_title: "Her terminalden veya ajandan Canlı İşlem gönder.",
      cli_desc: "macOS DistributedNotificationCenter ile çalışır — sıfır açık TCP portu, sıfır daemon. Swift derlemelerini veya yerel AI ajan işlerini çentikte takip et.",
      cli_sim_btn: "Yukarıdaki Simülatörde Çalıştır ↑",
      copy_btn: "Kopyala",
      copied_btn: "Kopyalandı ✓",
      inst_kicker: "30 SANİYEDE BAŞLA",
      inst_title: "Hazır paketi indir veya Swift 6 ile derle.",
      inst_sub: "Kaynaktan derlemek için yalnızca Apple Command Line Tools yeterlidir — Xcode gerekmez.",
      inst_opt1_t: "Hazır macOS Sürümü",
      inst_opt1_d: "En son Apple Silicon paketini indir, zip'ten çıkar, NotchFlow.app'i /Applications içine taşı ve başlat.",
      inst_opt2_t: "Kaynaktan Derle",
      faq_kicker: "SSS",
      faq_title: "Sık sorulan sorular",
      q1: "NotchFlow pil tüketir mi veya arka planda timer çalıştırır mı?",
      a1: "Hayır. Kapalıyken %0.0 boşta CPU ile çalışır. Medya, pil, takvim ve Canlı İşlem tamamen olay güdümlüdür; pano yalnızca açılınca okunur ve kamera kapanınca donanım LED'i anında söner.",
      q2: "Çentiksiz harici monitörlerde nasıl davranır?",
      a2: "NotchFlow özellikle yerleşik çentikli MacBook ekranı için tasarlandı (safeAreaInsets.top > 0). Sadece harici monitör kullanırken otomatik gizlenir ve uykuya geçer.",
      q3: "Chrome veya Xcode'un üst menü barını kapatır mı?",
      a3: "Hayır. İmleç çentiğin sağındaki veya solundaki menü bar alanına girdiği anda yatay mini gösterge 0 pt taşmayla fiziksel çentiğin içine geri çekilir; tüm menüler okunabilir ve tıklanabilir kalır.",
      q4: "İlk açılışta macOS Gatekeeper neden uyarı verebilir?",
      a4: "NotchFlow ücretli Apple Developer ID olmadan ad-hoc imzalanmış ücretsiz ve açık kaynak (MIT) bir projedir. İlk açılışta NotchFlow.app'e sağ tıklayıp Aç demen veya Sistem Ayarları → Gizlilik ve Güvenlik üzerinden onaylaman yeterlidir.",
      bottom_title: "MacBook çentiğini geri kazan.",
      bottom_sub: "Ücretsiz, %100 native Swift, sıfır telemetri, MIT açık kaynak.",
      footer_copy: "MIT Lisansı · Kubilay Türe tarafından Swift 6 ile geliştirildi",
      footer_rel: "Sürümler",
      footer_sec: "Gizlilik"
    }
  };

  // Inline SVG icons for dynamic state toggles
  const SVG_PAUSE = '<svg width="15" height="15" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><rect x="6" y="4" width="4" height="16" rx="1"/><rect x="14" y="4" width="4" height="16" rx="1"/></svg>';
  const SVG_PLAY = '<svg width="15" height="15" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><polygon points="6 4 20 12 6 20 6 4"/></svg>';
  const SVG_MOON = '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 3a6 6 0 0 0 9 9 9 9 0 1 1-9-9Z"/></svg>';
  const SVG_SUN = '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="4"/><path d="M12 2v2"/><path d="M12 20v2"/><path d="m4.93 4.93 1.41 1.41"/><path d="m17.66 17.66 1.41 1.41"/><path d="M2 12h2"/><path d="M20 12h2"/><path d="m6.34 17.66-1.41 1.41"/><path d="m19.07 4.93-1.41 1.41"/></svg>';
  const SVG_SPOTIFY = '<svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round"><path d="M5 10c4.5-1.5 9.5-1.2 14 .8"/><path d="M6.5 14c3.5-1.1 7.5-.9 11 .6"/><path d="M8 17.8c2.6-.7 5.5-.6 8 .5"/></svg>';
  const SVG_APPLE_MUSIC = '<svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><path d="M9 18V5l12-2v13"/><circle cx="6" cy="18" r="2.5"/><circle cx="18" cy="16" r="2.5"/></svg>';

  let currentLang = (navigator.language || "en").toLowerCase().startsWith("tr") ? "tr" : "en";
  let darkWall = true;
  let activeAwakeKey = null;
  let shelfCleared = false;

  // Dynamic localized Calendar date (yesterday / today / tomorrow)
  function renderCalendarDate(lang) {
    const locale = lang === "tr" ? "tr-TR" : "en-US";
    const now = new Date();
    const wkFmt = new Intl.DateTimeFormat(locale, { weekday: "short" });
    const moFmt = new Intl.DateTimeFormat(locale, { month: "short" });
    const wk2Fmt = new Intl.DateTimeFormat(locale, { weekday: "short" });

    const wkEl = document.getElementById("sim-wk");
    const moEl = document.getElementById("sim-mo");
    const dayEl = document.getElementById("sim-day");
    const stripEl = document.getElementById("sim-day-strip");

    if (wkEl) wkEl.textContent = wkFmt.format(now).replace(".", "").toLocaleUpperCase(locale);
    if (moEl) moEl.textContent = moFmt.format(now).replace(".", "").toLocaleUpperCase(locale);
    if (dayEl) dayEl.textContent = String(now.getDate());

    if (stripEl) {
      const offsets = [-1, 0, 1];
      stripEl.innerHTML = offsets.map((off) => {
        const d = new Date(now);
        d.setDate(now.getDate() + off);
        const label = wk2Fmt.format(d).replace(".", "").slice(0, 2).toLocaleUpperCase(locale);
        return `<div class="${off === 0 ? "today" : ""}"><span>${label}</span><b>${d.getDate()}</b></div>`;
      }).join("");
    }
  }

  // Live macOS clock
  function updateClock() {
    const el = document.getElementById("mb-clock");
    if (!el) return;
    const now = new Date();
    el.textContent = `${String(now.getHours()).padStart(2, "0")}:${String(now.getMinutes()).padStart(2, "0")}`;
  }
  updateClock();
  setInterval(updateClock, 30000);

  function syncDynamicLabels() {
    const dict = i18n[currentLang];
    const activePreset = document.querySelector(".sim-preset.active");
    const focusLbl = document.getElementById("sim-focus-label");
    if (activePreset && focusLbl) {
      focusLbl.textContent = currentLang === "tr" ? activePreset.dataset.nameTr : activePreset.dataset.nameEn;
    }

    const themeTitle = document.getElementById("sim-theme-title");
    if (themeTitle) {
      themeTitle.textContent = darkWall ? dict.sim_dark_mode : dict.sim_light_mode;
    }

    const awakeSub = document.getElementById("sim-awake-sub");
    if (awakeSub) {
      if (activeAwakeKey) {
        const durLabel = dict[activeAwakeKey] || "";
        awakeSub.textContent = currentLang === "tr" ? `Aktif · ${durLabel}` : `Active · ${durLabel}`;
      } else {
        awakeSub.textContent = dict.sim_choose_dur;
      }
    }

    const toggleBtn = document.getElementById("stage-toggle-btn");
    const island = document.getElementById("nf-island");
    if (toggleBtn && island) {
      toggleBtn.textContent = island.dataset.phase === "expanded" ? dict.ctrl_collapse : dict.ctrl_expand;
    }

    const shelfCount = document.getElementById("sim-shelf-count");
    const shelfReset = document.getElementById("sim-shelf-reset");
    const airdropSub = document.getElementById("sim-airdrop-sub");
    if (shelfCount && shelfReset && airdropSub) {
      shelfCount.textContent = shelfCleared ? dict.sim_0_staged : dict.sim_2_staged;
      shelfReset.textContent = shelfCleared ? dict.sim_restore : dict.sim_clear;
      airdropSub.textContent = shelfCleared ? dict.sim_send_0 : dict.sim_send_2;
    }

    renderCalendarDate(currentLang);
  }

  function applyLang(lang) {
    currentLang = lang;
    document.documentElement.lang = lang;
    const dict = i18n[lang];
    document.querySelectorAll("[data-i18n]").forEach((el) => {
      const k = el.getAttribute("data-i18n");
      if (dict[k]) el.textContent = dict[k];
    });
    document.querySelectorAll("[data-i18n-html]").forEach((el) => {
      const k = el.getAttribute("data-i18n-html");
      if (dict[k]) el.innerHTML = dict[k];
    });
    document.querySelectorAll(".lang-btn").forEach((b) => {
      b.classList.toggle("active", b.dataset.lang === lang);
    });
    syncDynamicLabels();
  }

  document.querySelectorAll(".lang-btn").forEach((btn) => {
    btn.addEventListener("click", () => applyLang(btn.dataset.lang));
  });

  // Mobile Navigation Drawer
  const menuBtn = document.getElementById("nav-menu-btn");
  const mobileDrawer = document.getElementById("mobile-drawer");
  if (menuBtn && mobileDrawer) {
    menuBtn.addEventListener("click", () => {
      const open = menuBtn.getAttribute("aria-expanded") === "true";
      menuBtn.setAttribute("aria-expanded", String(!open));
      mobileDrawer.hidden = open;
    });
    mobileDrawer.querySelectorAll("a").forEach((link) => {
      link.addEventListener("click", () => {
        menuBtn.setAttribute("aria-expanded", "false");
        mobileDrawer.hidden = true;
      });
    });
  }

  // Toast helper
  const toastEl = document.getElementById("sim-toast");
  let toastTimer = null;
  function showToast(msg) {
    toastEl.textContent = msg;
    toastEl.classList.add("show");
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => toastEl.classList.remove("show"), 2000);
  }

  // Interactive Notch Simulator
  const island = document.getElementById("nf-island");
  const macScreen = document.getElementById("mac-screen");
  const menubar = document.getElementById("mac-menubar");
  const toggleBtn = document.getElementById("stage-toggle-btn");
  const retractBtn = document.getElementById("stage-retract-btn");
  const liveBtn = document.getElementById("stage-live-btn");
  const tabMenuItem = document.getElementById("mb-tab-item");
  let closeTimer = null;
  let retractDemoTimer = null;
  let pinnedOpen = false;

  function setPhase(phase) {
    island.dataset.phase = phase;
    const isExpanded = phase === "expanded";
    macScreen.classList.toggle("island-expanded", isExpanded);
    if (!isExpanded) {
      island.style.transform = "translateX(-50%)";
    }
    if (toggleBtn) {
      toggleBtn.textContent = isExpanded ? i18n[currentLang].ctrl_collapse : i18n[currentLang].ctrl_expand;
      toggleBtn.classList.toggle("active", isExpanded);
    }
    if (retractBtn) {
      retractBtn.classList.toggle("active", phase === "retracted");
    }
  }

  // Expand on hover (desktop pointer) or tap on ambient pill (mobile/desktop)
  island.addEventListener("mouseenter", () => {
    if (window.matchMedia("(hover: hover)").matches) {
      clearTimeout(closeTimer);
      clearTimeout(retractDemoTimer);
      tabMenuItem?.classList.remove("mb-active");
      setPhase("expanded");
    }
  });

  document.getElementById("nf-ambient").addEventListener("click", () => {
    clearTimeout(closeTimer);
    pinnedOpen = true;
    setPhase("expanded");
  });

  island.addEventListener("mouseleave", () => {
    island.classList.remove("glow-left", "glow-right");
    island.style.transform = "translateX(-50%)";
    if (!pinnedOpen && window.matchMedia("(hover: hover)").matches) {
      closeTimer = setTimeout(() => setPhase("ambient"), 280);
    }
  });

  // Corner-reactive glow + subtle liquid tilt on desktop hover
  island.addEventListener("mousemove", (e) => {
    if (window.innerWidth <= 640) return;
    const r = island.getBoundingClientRect();
    const ux = (e.clientX - r.left) / r.width;
    const uy = (e.clientY - r.top) / r.height;
    island.classList.toggle("glow-left", ux < 0.48);
    island.classList.toggle("glow-right", ux >= 0.48);
    if (island.dataset.phase === "expanded" && uy > 0.28) {
      const dx = (ux - 0.5) * 6;
      const dy = Math.max(0, (uy - 0.35) * 5);
      island.style.transform = `translateX(calc(-50% + ${dx.toFixed(1)}px)) translateY(${dy.toFixed(1)}px)`;
    } else {
      island.style.transform = "translateX(-50%)";
    }
  });

  // Auto-retract when hovering Chrome's menu bar items outside the notch
  menubar.addEventListener("mousemove", (e) => {
    if (island.dataset.phase === "expanded") return;
    const r = island.getBoundingClientRect();
    const outsideNotch = e.clientX < r.left - 4 || e.clientX > r.right + 4;
    if (outsideNotch) {
      setPhase("retracted");
    }
  });
  menubar.addEventListener("mouseleave", () => {
    if (island.dataset.phase === "retracted") {
      setTimeout(() => {
        if (island.dataset.phase === "retracted") setPhase("ambient");
      }, 280);
    }
  });

  document.getElementById("nf-collapse-btn").addEventListener("click", (e) => {
    e.stopPropagation();
    pinnedOpen = false;
    setPhase("ambient");
  });

  toggleBtn.addEventListener("click", () => {
    clearTimeout(retractDemoTimer);
    tabMenuItem?.classList.remove("mb-active");
    if (island.dataset.phase === "expanded") {
      pinnedOpen = false;
      setPhase("ambient");
    } else {
      pinnedOpen = true;
      setPhase("expanded");
    }
  });

  retractBtn.addEventListener("click", () => {
    clearTimeout(retractDemoTimer);
    pinnedOpen = false;
    setPhase("retracted");
    tabMenuItem?.classList.add("mb-active");
    showToast(
      currentLang === "tr"
        ? "Menü bar aktif: Çentik 0 pt taşmayla fiziksel alana çekildi"
        : "Menu bar active: Pill retracted flush into hardware notch (0 pt overlap)"
    );
    retractDemoTimer = setTimeout(() => {
      tabMenuItem?.classList.remove("mb-active");
      if (island.dataset.phase === "retracted") setPhase("ambient");
    }, 2600);
  });

  document.getElementById("try-notch-btn").addEventListener("click", () => {
    document.getElementById("simulator").scrollIntoView({ behavior: "smooth", block: "center" });
    pinnedOpen = true;
    setPhase("expanded");
  });

  // Tab Switching
  function selectTab(tabName) {
    document.querySelectorAll(".nf-tab").forEach((t) => {
      t.classList.toggle("active", t.dataset.tab === tabName);
    });
    document.querySelectorAll(".nf-body").forEach((p) => {
      p.classList.toggle("active", p.dataset.panel === tabName);
    });
  }
  document.querySelectorAll(".nf-tab").forEach((tab) => {
    tab.addEventListener("click", (e) => {
      e.stopPropagation();
      selectTab(tab.dataset.tab);
    });
  });

  // Media Player Simulation
  const tracks = [
    { title: "Midnight City", artist: "M83 · Spotify", dur: 243, pos: 96, bg: "linear-gradient(135deg, #2b7cff, #7f4dff 55%, #16182c)", badge: "#1ed760", badgeColor: "#041309", icon: SVG_SPOTIFY },
    { title: "Holding Out for a Hero", artist: "Bonnie Tyler · Spotify", dur: 262, pos: 54, bg: "linear-gradient(135deg, #f97316, #b91c1c 58%, #1c1018)", badge: "#1ed760", badgeColor: "#041309", icon: SVG_SPOTIFY },
    { title: "Instant Crush", artist: "Daft Punk · Apple Music", dur: 337, pos: 112, bg: "linear-gradient(135deg, #ec4899, #6366f1 55%, #131129)", badge: "#fa2d48", badgeColor: "#ffffff", icon: SVG_APPLE_MUSIC }
  ];
  let trackIdx = 0;
  let playing = true;

  function fmt(sec) {
    const s = Math.max(0, Math.floor(sec));
    return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, "0")}`;
  }
  function renderTrack() {
    const t = tracks[trackIdx];
    document.getElementById("sim-track-title").textContent = t.title;
    document.getElementById("sim-track-artist").textContent = t.artist;
    document.getElementById("sim-art").style.background = t.bg;
    const ambArt = document.getElementById("nf-amb-art");
    if (ambArt) ambArt.style.background = t.bg;
    const badgeEl = document.getElementById("sim-art-badge");
    badgeEl.style.background = t.badge;
    badgeEl.style.color = t.badgeColor;
    badgeEl.innerHTML = t.icon;
    document.getElementById("sim-art").classList.toggle("paused", !playing);
    document.getElementById("sim-wave").classList.toggle("playing", playing);
    document.getElementById("sim-play").innerHTML = playing ? SVG_PAUSE : SVG_PLAY;
    document.getElementById("sim-scrub-fill").style.width = `${(t.pos / t.dur) * 100}%`;
    document.getElementById("sim-time-cur").textContent = fmt(t.pos);
    document.getElementById("sim-time-rem").textContent = `-${fmt(t.dur - t.pos)}`;
  }
  document.getElementById("sim-play").addEventListener("click", () => { playing = !playing; renderTrack(); });
  document.getElementById("sim-prev").addEventListener("click", () => { trackIdx = (trackIdx - 1 + tracks.length) % tracks.length; playing = true; renderTrack(); });
  document.getElementById("sim-next").addEventListener("click", () => { trackIdx = (trackIdx + 1) % tracks.length; playing = true; renderTrack(); });
  document.getElementById("sim-scrub-track").addEventListener("click", (e) => {
    const r = e.currentTarget.getBoundingClientRect();
    const ratio = Math.min(1, Math.max(0, (e.clientX - r.left) / r.width));
    tracks[trackIdx].pos = Math.round(tracks[trackIdx].dur * ratio);
    renderTrack();
  });
  setInterval(() => {
    if (playing) {
      tracks[trackIdx].pos = (tracks[trackIdx].pos + 1) % tracks[trackIdx].dur;
      renderTrack();
    }
  }, 1000);
  renderTrack();

  // Focus / Pomodoro Simulation
  let focusTotal = 25 * 60;
  let focusRem = 25 * 60;
  let focusRunning = false;

  function renderFocus() {
    document.getElementById("sim-timer-digits").textContent = fmt(focusRem);
    document.getElementById("sim-timer-digits").classList.toggle("running", focusRunning);
    document.getElementById("sim-f-toggle").innerHTML = focusRunning ? SVG_PAUSE : SVG_PLAY;
    const pct = Math.max(4, ((focusTotal - focusRem) / focusTotal) * 100);
    document.getElementById("sim-timer-fill").style.width = `${pct}%`;
  }
  document.getElementById("sim-f-toggle").addEventListener("click", () => { focusRunning = !focusRunning; renderFocus(); });
  document.getElementById("sim-f-reset").addEventListener("click", () => { focusRunning = false; focusRem = focusTotal; renderFocus(); });
  document.getElementById("sim-f-plus").addEventListener("click", () => { focusTotal += 300; focusRem += 300; renderFocus(); });
  document.querySelectorAll(".sim-preset").forEach((btn) => {
    btn.addEventListener("click", () => {
      document.querySelectorAll(".sim-preset").forEach((b) => b.classList.remove("active"));
      btn.classList.add("active");
      const mins = Number(btn.dataset.mins);
      focusTotal = mins * 60;
      focusRem = focusTotal;
      focusRunning = false;
      document.getElementById("sim-focus-label").textContent = currentLang === "tr" ? btn.dataset.nameTr : btn.dataset.nameEn;
      renderFocus();
    });
  });
  setInterval(() => {
    if (focusRunning && focusRem > 0) {
      focusRem -= 1;
      renderFocus();
    }
  }, 1000);

  // Shelf interactions
  const shelfCards = document.getElementById("sim-shelf-cards");
  const shelfEmpty = document.getElementById("sim-shelf-empty");
  const shelfBadge = document.getElementById("shelf-badge");
  document.getElementById("sim-shelf-reset").addEventListener("click", () => {
    shelfCleared = !shelfCleared;
    shelfCards.hidden = shelfCleared;
    shelfEmpty.hidden = !shelfCleared;
    shelfBadge.textContent = shelfCleared ? "0" : "2";
    shelfBadge.hidden = shelfCleared;
    syncDynamicLabels();
  });
  document.getElementById("sim-nobg-btn").addEventListener("click", () => {
    showToast(currentLang === "tr" ? "Apple Vision: Arka plan yerel olarak silindi" : "Apple Vision: Background removed locally");
  });
  document.getElementById("sim-airdrop-btn").addEventListener("click", () => {
    showToast(currentLang === "tr" ? "AirDrop paylaşım penceresi açıldı" : "AirDrop share sheet opened");
  });
  document.querySelectorAll("[data-share]").forEach((btn) => {
    btn.addEventListener("click", () => {
      const name = btn.getAttribute("data-share");
      showToast(currentLang === "tr" ? `AirDrop ile paylaşılıyor: ${name}` : `Sharing via AirDrop: ${name}`);
    });
  });

  // Tools interactions (Keep Awake Picker + Theme)
  const toolsGrid = document.getElementById("sim-tools-grid");
  const awakePicker = document.getElementById("sim-awake-picker");
  const awakeTile = document.getElementById("sim-tool-awake");
  const awakeStop = document.getElementById("sim-awake-stop");

  awakeTile.addEventListener("click", () => {
    toolsGrid.hidden = true;
    awakePicker.hidden = false;
  });
  document.getElementById("sim-awake-back").addEventListener("click", () => {
    awakePicker.hidden = true;
    toolsGrid.hidden = false;
  });
  awakeStop.addEventListener("click", () => {
    activeAwakeKey = null;
    awakeTile.classList.remove("active-amber");
    awakeStop.hidden = true;
    document.querySelectorAll(".sim-dur-btn").forEach((b) => b.classList.remove("selected"));
    awakePicker.hidden = true;
    toolsGrid.hidden = false;
    syncDynamicLabels();
  });
  document.querySelectorAll(".sim-dur-btn").forEach((btn) => {
    btn.addEventListener("click", () => {
      document.querySelectorAll(".sim-dur-btn").forEach((b) => b.classList.remove("selected"));
      btn.classList.add("selected");
      activeAwakeKey = btn.dataset.durKey;
      awakeTile.classList.add("active-amber");
      awakeStop.hidden = false;
      awakePicker.hidden = true;
      toolsGrid.hidden = false;
      syncDynamicLabels();
      const durLabel = i18n[currentLang][activeAwakeKey] || "";
      showToast(currentLang === "tr" ? `Uyanık Tut aktif: ${durLabel}` : `Keep Awake active: ${durLabel}`);
    });
  });

  const themeIco = document.getElementById("sim-theme-ico");
  const themeTile = document.getElementById("sim-tool-theme");
  themeTile.addEventListener("click", () => {
    darkWall = !darkWall;
    macScreen.classList.toggle("light-wall", !darkWall);
    themeTile.classList.toggle("active-indigo", darkWall);
    themeTile.classList.toggle("active-amber", !darkWall);
    themeIco.innerHTML = darkWall ? SVG_MOON : SVG_SUN;
    themeIco.classList.toggle("sim-ico-indigo", darkWall);
    themeIco.classList.toggle("sim-ico-amber", !darkWall);
    syncDynamicLabels();
  });

  document.getElementById("sim-tool-shot").addEventListener("click", () => {
    showToast(currentLang === "tr" ? "Ekran görüntüsü panoya kopyalandı" : "Screenshot copied to clipboard");
  });
  document.getElementById("sim-tool-lock").addEventListener("click", () => {
    showToast(currentLang === "tr" ? "Ekran kilitleme tetiklendi" : "Lock Screen triggered");
  });

  // Clipboard copy buttons
  document.querySelectorAll("[data-copy]").forEach((btn) => {
    btn.addEventListener("click", () => {
      const txt = btn.getAttribute("data-copy");
      navigator.clipboard?.writeText(txt).catch(() => {});
      showToast(currentLang === "tr" ? `Kopyalandı: ${txt}` : `Copied: ${txt}`);
    });
  });

  // Calendar Join & CLI Simulation
  document.getElementById("sim-join-btn").addEventListener("click", () => {
    showToast(currentLang === "tr" ? "Google Meet toplantısı açılıyor..." : "Joining Google Meet...");
  });

  document.getElementById("copy-cli-btn").addEventListener("click", (e) => {
    const code = document.getElementById("cli-code").textContent;
    navigator.clipboard?.writeText(code).catch(() => {});
    const btn = e.currentTarget;
    btn.textContent = i18n[currentLang].copied_btn;
    setTimeout(() => { btn.textContent = i18n[currentLang].copy_btn; }, 1600);
  });

  let liveStepTimer = null;
  function runLiveActivityDemo(scrollToSim) {
    if (scrollToSim) {
      document.getElementById("simulator").scrollIntoView({ behavior: "smooth", block: "center" });
    }
    clearInterval(liveStepTimer);
    pinnedOpen = true;
    setPhase("expanded");
    selectTab("calendar");
    let pct = 20;
    const fill = document.getElementById("sim-live-fill");
    const pctEl = document.getElementById("sim-live-pct");
    const titleEl = document.getElementById("sim-live-title");
    titleEl.textContent = "Swift Build";
    fill.style.width = `${pct}%`;
    pctEl.textContent = `${pct}%`;
    liveStepTimer = setInterval(() => {
      pct = Math.min(100, pct + 16);
      fill.style.width = `${pct}%`;
      pctEl.textContent = `${pct}%`;
      if (pct >= 100) {
        clearInterval(liveStepTimer);
        showToast(currentLang === "tr" ? "Swift Build Tamamlandı ✓" : "Swift Build Completed ✓");
      }
    }, 340);
  }

  document.getElementById("simulate-cli-btn").addEventListener("click", () => runLiveActivityDemo(true));
  if (liveBtn) {
    liveBtn.addEventListener("click", () => runLiveActivityDemo(false));
  }

  // Initialize language & dynamic labels
  applyLang(currentLang);
})();
