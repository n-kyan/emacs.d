;;; crimson-mono-theme.el --- A dark theme where everything is a shade of red -*- lexical-binding: t; -*-

;;; Commentary:
;; Monochrome red theme.  Syntax elements are told apart by brightness,
;; bold and italic rather than by hue.  To tweak it, change the hex
;; values in the `let' block below; every face pulls from that palette.

;;; Code:

(deftheme crimson-mono "A dark monochrome theme in shades of red.")

(let (;; Backgrounds: near-black with a red tint, getting lighter
      (bg        "#000000")   ; main background (pure black: display zones switch off)
      (bg-alt    "#1c0b0c")   ; mode line, code blocks
      (bg-hl     "#2a1012")   ; current line
      (bg-region "#45161a")   ; selected text
      ;; Foregrounds: dim → bright
      (fg-faint  "#5e2a2e")   ; line numbers, fringe details
      (fg-dim    "#8c4448")   ; comments
      (fg-mid    "#c0585c")   ; types, builtins
      (fg        "#e6a8a8")   ; normal text (pale rose)
      (fg-bright "#ffd6d2")   ; strings, emphasis (almost white-pink)
      ;; Accents: saturated reds
      (red       "#ff4a4a")   ; keywords, cursor
      (red-deep  "#d0303a")   ; functions
      (red-warm  "#ff7a5c")   ; constants, numbers (slight orange lean)
      ;; Diff backgrounds: added is brighter than removed
      (bg-added   "#3a1310")
      (bg-added-hi "#5a1d18")
      (bg-removed "#160606")
      (bg-removed-hi "#240a0a"))

  (custom-theme-set-faces
   'crimson-mono

   ;; --- Basics ---------------------------------------------------------
   `(default ((t (:background ,bg :foreground ,fg))))
   `(cursor ((t (:background ,red))))
   `(region ((t (:background ,bg-region :extend t))))
   `(highlight ((t (:background ,bg-hl))))
   `(hl-line ((t (:background ,bg-hl :extend t))))
   `(fringe ((t (:background ,bg))))
   `(vertical-border ((t (:foreground ,bg-hl))))
   `(window-divider ((t (:foreground ,bg-hl))))
   `(minibuffer-prompt ((t (:foreground ,red :weight bold))))
   `(link ((t (:foreground ,fg-bright :underline t))))
   `(link-visited ((t (:foreground ,fg-mid :underline t))))
   `(shadow ((t (:foreground ,fg-dim))))
   `(error ((t (:foreground ,red :weight bold))))
   `(warning ((t (:foreground ,red-warm :weight bold))))
   `(success ((t (:foreground ,fg-bright :weight bold))))
   `(line-number ((t (:foreground ,fg-faint :background ,bg))))
   `(line-number-current-line ((t (:foreground ,red :background ,bg-hl :weight bold))))
   `(show-paren-match ((t (:background ,bg-region :foreground ,fg-bright :weight bold))))
   `(show-paren-mismatch ((t (:background ,red :foreground ,bg))))
   `(isearch ((t (:background ,red :foreground ,bg :weight bold))))
   `(lazy-highlight ((t (:background ,bg-region :foreground ,fg-bright))))
   `(trailing-whitespace ((t (:background ,red-deep))))

   ;; --- Mode line ------------------------------------------------------
   `(mode-line ((t (:background ,bg-region :foreground ,fg-bright :box nil))))
   `(mode-line-inactive ((t (:background ,bg-alt :foreground ,fg-dim :box nil))))
   `(mode-line-buffer-id ((t (:weight bold))))

   ;; --- Code (font-lock) -----------------------------------------------
   ;; Brightness + weight/slant carry the meaning instead of hue.
   `(font-lock-comment-face ((t (:foreground ,fg-dim :slant italic))))
   `(font-lock-comment-delimiter-face ((t (:foreground ,fg-faint :slant italic))))
   `(font-lock-doc-face ((t (:foreground ,fg-mid :slant italic))))
   `(font-lock-string-face ((t (:foreground ,fg-bright))))
   `(font-lock-keyword-face ((t (:foreground ,red :weight bold))))
   `(font-lock-builtin-face ((t (:foreground ,fg-mid :weight bold))))
   `(font-lock-function-name-face ((t (:foreground ,red-deep :weight bold))))
   `(font-lock-variable-name-face ((t (:foreground ,fg))))
   `(font-lock-type-face ((t (:foreground ,fg-mid))))
   `(font-lock-constant-face ((t (:foreground ,red-warm))))
   `(font-lock-number-face ((t (:foreground ,red-warm))))
   `(font-lock-preprocessor-face ((t (:foreground ,fg-mid :slant italic))))
   `(font-lock-warning-face ((t (:foreground ,red :weight bold :underline t))))
   `(font-lock-negation-char-face ((t (:foreground ,red))))
   `(font-lock-regexp-grouping-construct ((t (:foreground ,red-warm :weight bold))))

   ;; --- Org ------------------------------------------------------------
   `(org-document-title ((t (:foreground ,fg-bright :weight bold))))
   `(org-document-info ((t (:foreground ,fg-mid))))
   `(org-level-1 ((t (:foreground ,red :weight bold))))
   `(org-level-2 ((t (:foreground ,red-warm :weight bold))))
   `(org-level-3 ((t (:foreground ,fg-bright :weight bold))))
   `(org-level-4 ((t (:foreground ,fg :weight bold))))
   `(org-level-5 ((t (:foreground ,fg-mid :weight bold))))
   `(org-level-6 ((t (:foreground ,fg-dim :weight bold))))
   `(org-todo ((t (:foreground ,red :weight bold))))
   `(org-done ((t (:foreground ,fg-dim :weight bold))))
   `(org-headline-done ((t (:foreground ,fg-dim))))
   `(org-priority ((t (:foreground ,red-warm))))
   `(org-tag ((t (:foreground ,fg-mid :weight normal))))
   `(org-date ((t (:foreground ,fg-mid :underline t))))
   `(org-special-keyword ((t (:foreground ,fg-dim))))
   `(org-drawer ((t (:foreground ,fg-faint))))
   `(org-property-value ((t (:foreground ,fg-mid))))
   `(org-meta-line ((t (:foreground ,fg-dim))))
   `(org-block ((t (:background ,bg-alt :extend t))))
   `(org-block-begin-line ((t (:foreground ,fg-dim :background ,bg-alt :extend t))))
   `(org-block-end-line ((t (:foreground ,fg-dim :background ,bg-alt :extend t))))
   `(org-quote ((t (:foreground ,fg :slant italic :background ,bg-alt :extend t))))
   `(org-code ((t (:foreground ,red-warm))))
   `(org-verbatim ((t (:foreground ,fg-bright))))
   `(org-table ((t (:foreground ,fg-mid))))
   `(org-formula ((t (:foreground ,red-warm))))
   `(org-link ((t (:inherit link))))
   `(org-footnote ((t (:foreground ,fg-mid :underline t))))
   `(org-checkbox ((t (:foreground ,red :weight bold))))
   `(org-checkbox-statistics-todo ((t (:foreground ,red :weight bold))))
   `(org-checkbox-statistics-done ((t (:foreground ,fg-dim :weight bold))))
   `(org-ellipsis ((t (:foreground ,fg-dim))))
   `(org-latex-and-related ((t (:foreground ,red-warm))))

   ;; --- Org agenda / home screen ---------------------------------------
   `(org-agenda-structure ((t (:foreground ,red :weight bold))))
   `(org-agenda-date ((t (:foreground ,fg-mid))))
   `(org-agenda-date-weekend ((t (:foreground ,fg-mid))))
   `(org-agenda-date-today ((t (:foreground ,red :weight bold))))
   `(org-agenda-current-time ((t (:foreground ,red-warm))))
   `(org-agenda-done ((t (:foreground ,fg-dim))))
   `(org-time-grid ((t (:foreground ,fg-faint))))
   `(org-scheduled ((t (:foreground ,fg))))
   `(org-scheduled-today ((t (:foreground ,fg-bright :weight bold))))
   `(org-scheduled-previously ((t (:foreground ,red-warm))))
   `(org-upcoming-deadline ((t (:foreground ,red-warm))))
   `(org-upcoming-distant-deadline ((t (:foreground ,fg-mid))))
   `(org-imminent-deadline ((t (:foreground ,red :weight bold))))
   `(org-warning ((t (:foreground ,red :weight bold))))

   ;; --- Tabs, header line, help ----------------------------------------
   `(tab-bar ((t (:background ,bg-alt :foreground ,fg-dim))))
   `(tab-bar-tab ((t (:background ,bg-region :foreground ,fg-bright :weight bold :box nil))))
   `(tab-bar-tab-inactive ((t (:background ,bg-alt :foreground ,fg-dim :box nil))))
   `(header-line ((t (:background ,bg-alt :foreground ,fg))))
   `(help-key-binding ((t (:background ,bg-alt :foreground ,red-warm :box nil))))
   `(match ((t (:background ,bg-region :foreground ,fg-bright :weight bold))))
   `(secondary-selection ((t (:background ,bg-hl :extend t))))

   ;; --- Completion (Vertico, Orderless, Marginalia, Consult) -----------
   `(vertico-current ((t (:background ,bg-region :foreground ,fg-bright :weight bold :extend t))))
   `(completions-common-part ((t (:foreground ,red :weight bold))))
   `(completions-first-difference ((t (:foreground ,fg-bright :weight bold))))
   `(completions-highlight ((t (:background ,bg-region :foreground ,fg-bright))))
   `(orderless-match-face-0 ((t (:foreground ,red :weight bold))))
   `(orderless-match-face-1 ((t (:foreground ,red-warm :weight bold))))
   `(orderless-match-face-2 ((t (:foreground ,fg-bright :weight bold))))
   `(orderless-match-face-3 ((t (:foreground ,red-deep :weight bold))))
   `(marginalia-documentation ((t (:foreground ,fg-dim :slant italic))))
   `(marginalia-key ((t (:foreground ,red-warm))))
   `(marginalia-file-priv-dir ((t (:foreground ,red))))
   `(consult-preview-line ((t (:background ,bg-hl :extend t))))
   `(consult-highlight-match ((t (:foreground ,red :weight bold))))
   ;; Ghost-text completion: dim, so it reads as a suggestion
   `(completion-preview ((t (:foreground ,fg-faint))))
   `(completion-preview-exact ((t (:foreground ,fg-dim :underline t))))

   ;; --- Magit and diffs --------------------------------------------------
   ;; Added = brighter text on a lighter red; removed = dim text on near-black.
   `(diff-added ((t (:background ,bg-added :foreground ,fg-bright :extend t))))
   `(diff-removed ((t (:background ,bg-removed :foreground ,fg-dim :extend t))))
   `(diff-refine-added ((t (:background ,bg-added-hi :foreground ,fg-bright :weight bold))))
   `(diff-refine-removed ((t (:background ,bg-removed-hi :foreground ,fg-mid :strike-through t))))
   `(diff-header ((t (:background ,bg-alt :foreground ,fg))))
   `(diff-file-header ((t (:background ,bg-alt :foreground ,fg-bright :weight bold))))
   `(diff-hunk-header ((t (:background ,bg-alt :foreground ,fg-mid))))
   `(magit-diff-added ((t (:background ,bg-added :foreground ,fg :extend t))))
   `(magit-diff-added-highlight ((t (:background ,bg-added-hi :foreground ,fg-bright :extend t))))
   `(magit-diff-removed ((t (:background ,bg-removed :foreground ,fg-dim :extend t))))
   `(magit-diff-removed-highlight ((t (:background ,bg-removed-hi :foreground ,fg-mid :extend t))))
   `(magit-diff-context ((t (:foreground ,fg-faint :extend t))))
   `(magit-diff-context-highlight ((t (:background ,bg-alt :foreground ,fg-dim :extend t))))
   `(magit-diff-hunk-heading ((t (:background ,bg-alt :foreground ,fg-mid :extend t))))
   `(magit-diff-hunk-heading-highlight ((t (:background ,bg-region :foreground ,fg-bright :extend t))))
   `(magit-diff-file-heading ((t (:foreground ,fg-bright :weight bold))))
   `(magit-diff-file-heading-highlight ((t (:background ,bg-hl :extend t))))
   `(magit-section-heading ((t (:foreground ,red :weight bold))))
   `(magit-section-highlight ((t (:background ,bg-hl :extend t))))
   `(magit-branch-local ((t (:foreground ,red-warm :weight bold))))
   `(magit-branch-remote ((t (:foreground ,fg-mid :weight bold))))
   `(magit-branch-current ((t (:foreground ,red :weight bold :box t))))
   `(magit-head ((t (:foreground ,red :weight bold))))
   `(magit-hash ((t (:foreground ,fg-dim))))
   `(magit-tag ((t (:foreground ,red-warm))))
   `(magit-log-author ((t (:foreground ,fg-mid))))
   `(magit-log-date ((t (:foreground ,fg-dim))))
   `(magit-log-graph ((t (:foreground ,fg-dim))))
   `(magit-dimmed ((t (:foreground ,fg-faint))))
   `(magit-filename ((t (:foreground ,fg))))
   `(magit-mode-line-process ((t (:foreground ,red-warm))))

   ;; --- Dired ------------------------------------------------------------
   `(dired-directory ((t (:foreground ,red :weight bold))))
   `(dired-symlink ((t (:foreground ,red-warm :slant italic))))
   `(dired-header ((t (:foreground ,fg-bright :weight bold))))
   `(dired-marked ((t (:background ,bg-region :foreground ,fg-bright :weight bold))))
   `(dired-flagged ((t (:foreground ,red :weight bold :underline t))))
   `(dired-ignored ((t (:foreground ,fg-faint))))
   `(dired-perm-write ((t (:foreground ,fg-mid))))

   ;; --- Eglot / Flymake / Eldoc / compile (C-c r) -----------------------
   `(flymake-error ((t (:underline (:style wave :color ,red)))))
   `(flymake-warning ((t (:underline (:style wave :color ,red-warm)))))
   `(flymake-note ((t (:underline (:style wave :color ,fg-mid)))))
   `(eglot-highlight-symbol-face ((t (:background ,bg-hl :weight bold))))
   `(eglot-inlay-hint-face ((t (:foreground ,fg-faint))))
   `(eldoc-highlight-function-argument ((t (:foreground ,red :weight bold))))
   `(compilation-error ((t (:foreground ,red :weight bold))))
   `(compilation-warning ((t (:foreground ,red-warm :weight bold))))
   `(compilation-info ((t (:foreground ,fg-bright))))
   `(compilation-line-number ((t (:foreground ,fg-mid))))
   `(compilation-mode-line-exit ((t (:foreground ,fg-bright :weight bold))))
   `(compilation-mode-line-fail ((t (:foreground ,red :weight bold))))

   ;; --- Terminal colors (Ghostel, compile output) -----------------------
   ;; Programs ask for green/blue/etc.; map each to a distinct red-family shade.
   `(ansi-color-black ((t (:foreground ,fg-faint :background ,bg))))
   `(ansi-color-red ((t (:foreground ,red :background ,red))))
   `(ansi-color-green ((t (:foreground ,fg-bright :background ,fg-bright))))
   `(ansi-color-yellow ((t (:foreground ,red-warm :background ,red-warm))))
   `(ansi-color-blue ((t (:foreground ,fg-mid :background ,fg-mid))))
   `(ansi-color-magenta ((t (:foreground ,red-deep :background ,red-deep))))
   `(ansi-color-cyan ((t (:foreground ,fg :background ,fg))))
   `(ansi-color-white ((t (:foreground ,fg-bright :background ,fg-bright))))
   `(ansi-color-bright-black ((t (:foreground ,fg-dim :background ,fg-dim))))
   `(ansi-color-bright-red ((t (:foreground "#ff6b6b" :background "#ff6b6b"))))
   `(ansi-color-bright-green ((t (:foreground "#ffe8e4" :background "#ffe8e4"))))
   `(ansi-color-bright-yellow ((t (:foreground "#ff9a7a" :background "#ff9a7a"))))
   `(ansi-color-bright-blue ((t (:foreground "#d87a7e" :background "#d87a7e"))))
   `(ansi-color-bright-magenta ((t (:foreground "#e8474f" :background "#e8474f"))))
   `(ansi-color-bright-cyan ((t (:foreground "#f0bcbc" :background "#f0bcbc"))))
   `(ansi-color-bright-white ((t (:foreground "#ffffff" :background "#ffffff"))))))

;;;###autoload
(when load-file-name
  (add-to-list 'custom-theme-load-path
               (file-name-directory load-file-name)))

(provide-theme 'crimson-mono)

;;; crimson-mono-theme.el ends here
