;;; init.el --- My Emacs config  -*- lexical-binding: t -*-
;; Sections start with ";;; ". In this file, M-x outline-minor-mode
;; lets you fold them with TAB on a heading line.

;;; Emacs's own settings file
;; Emacs saves menu/customize settings and the installed-package list here,
;; so they don't get mixed into this file.
(setq custom-file (expand-file-name "custom.el" user-emacs-directory))
(load custom-file 'noerror)

;;; Packages
(require 'package)
(add-to-list 'package-archives
             '("melpa" . "https://melpa.org/packages/") t)

;; My own elisp lives in lisp/
(add-to-list 'load-path (expand-file-name "lisp" user-emacs-directory))

;; Give Emacs your shell's PATH (Mac apps opened from the Dock don't get it)
(use-package exec-path-from-shell
  :ensure t
  :config
  (when (memq window-system '(mac ns))
    (exec-path-from-shell-initialize)))

;;; macOS
(when (eq system-type 'darwin)
  (setq mac-right-command-modifier 'meta
        mac-option-modifier 'none))

;; emacs -a command opens files in main frame instead of a new one
(setq ns-pop-up-frames nil)

;; Use GNU ls for Dired if installed (brew install coreutils); macOS's ls lacks options Dired wants
(when (executable-find "gls")
  (setq insert-directory-program "gls"))

;;; Dired (file manager): plain Dired, tidied up
(with-eval-after-load 'dired
  (when (executable-find "gls")
    ;; -a all files, -l details, -h readable sizes, folders listed first
    (setq dired-listing-switches "-alh --group-directories-first"))
  (setq delete-by-moving-to-trash t        ; D sends files to the macOS Trash
        dired-dwim-target t                ; with two Dired windows, copy/move suggests the other one
        dired-kill-when-opening-new-dired-buffer t)) ; entering a folder doesn't pile up buffers
(add-hook 'dired-mode-hook #'dired-hide-details-mode)  ; ( toggles permissions/owner/date back on
(setq global-auto-revert-non-file-buffers t)  ; Dired refreshes itself when files change

;;; Look
(add-to-list 'default-frame-alist '(fullscreen . fullboth))
(scroll-bar-mode -1)

;; Fonts: IBM Plex Mono everywhere (install: brew install --cask font-ibm-plex-mono)
(set-face-attribute 'default nil :family "IBM Plex Mono" :height 140)
(set-face-attribute 'fixed-pitch nil :family "IBM Plex Mono")
(set-face-attribute 'variable-pitch nil :family "IBM Plex Mono")

;; Keep it that way: themes and packages sometimes set their own font or size
;; (e.g. bigger Org headings). After any theme or package loads, reset every
;; face to inherit IBM Plex Mono at 14pt.
(defun my/enforce-font ()
  "Make every face use the default font and size."
  (dolist (face (face-list))
    (unless (memq face '(default fixed-pitch variable-pitch))
      (unless (eq (face-attribute face :height nil) 'unspecified)
        (set-face-attribute face nil :height 'unspecified))
      (unless (eq (face-attribute face :family nil) 'unspecified)
        (set-face-attribute face nil :family 'unspecified))))
  (set-face-attribute 'default nil :family "IBM Plex Mono" :height 140)
  (set-face-attribute 'fixed-pitch nil :family "IBM Plex Mono" :height 1.0)
  (set-face-attribute 'variable-pitch nil :family "IBM Plex Mono" :height 1.0))

(defvar my/enforce-font-timer nil)
(defun my/enforce-font-soon (&rest _)
  "Run `my/enforce-font' once things settle (many loads in a row = one run)."
  (when (timerp my/enforce-font-timer) (cancel-timer my/enforce-font-timer))
  (setq my/enforce-font-timer (run-with-idle-timer 0.3 nil #'my/enforce-font)))
(add-hook 'enable-theme-functions #'my/enforce-font-soon)
(add-hook 'after-load-functions #'my/enforce-font-soon)
;; At startup, settle fonts right away (before the home screen is drawn), not later
(add-hook 'after-init-hook #'my/enforce-font)

;; Themes: monokai-pro by day, crimson-mono (your own, in themes/) by night.
;; Night starts at the later of sunset or 20:00 and lasts until 6:00.
;; The home-screen banner follows the same schedule (via `my/daytime-p').
(use-package monokai-pro-theme
  :ensure t
  :defer t)
(add-to-list 'custom-theme-load-path (expand-file-name "themes" user-emacs-directory))

(defvar my/day-theme 'monokai-pro)
(defvar my/night-theme 'crimson-mono)

;; Built-in sunrise/sunset calculator (also powers M-x sunrise-sunset)
(require 'solar)
;; Where you are, so sunset can be worked out. Set to Denver (your Mac's time
;; zone); change to your own city's coordinates for exact times.
(setq calendar-latitude 39.74
      calendar-longitude -104.99)

;; Night never starts before this hour (20.0 = 8:00pm), even if the sun sets earlier
(defvar my/night-start-earliest 21.5)

(defun my/night-start-hour ()
  "Hour night starts today, as a decimal (20.5 = 8:30pm).
The later of today's sunset and `my/night-start-earliest'."
  (let* ((now (decode-time))
         (sunset (car (nth 1 (solar-sunrise-sunset
                              (list (decoded-time-month now)
                                    (decoded-time-day now)
                                    (decoded-time-year now)))))))
    ;; sunset is nil in places where the sun doesn't set that day
    (max my/night-start-earliest (or sunset 0))))

(defun my/daytime-p ()
  "Non-nil from 6:00 until night starts (see `my/night-start-hour')."
  (let* ((now (decode-time))
         (hour (+ (decoded-time-hour now) (/ (decoded-time-minute now) 60.0))))
    (and (>= hour 6) (< hour (my/night-start-hour)))))

(defun my/apply-time-theme ()
  "Load the day or night theme if it isn't already on (and swap the banner)."
  (let ((theme (if (my/daytime-p) my/day-theme my/night-theme)))
    (unless (equal custom-enabled-themes (list theme))
      (mapc #'disable-theme custom-enabled-themes)  ; themes stack, so clear first
      (load-theme theme t)
      (when (fboundp 'my/home-refresh) (my/home-refresh)))))

(my/apply-time-theme)
;; Check every 5 minutes; it only does something at 6:00 and when night starts
(run-at-time 300 300 #'my/apply-time-theme)

;;; Files: backups, auto-saves, lock files
;; Keep Emacs's safety copies in one folder instead of next to every file.
;; - Backups (file~): the previous version, saved when you first save an edit.
;; - Auto-saves (#file#): unsaved work, written every few seconds in case of a crash.
;; - Lock files (.#file): mark a file as being edited, so a second Emacs warns you.
(let ((backups (expand-file-name "backups/" user-emacs-directory))
      (autosaves (expand-file-name "auto-saves/" user-emacs-directory)))
  (make-directory backups t)
  (make-directory autosaves t)
  (setq backup-directory-alist `(("." . ,backups))
        auto-save-file-name-transforms `((".*" ,autosaves t))
        lock-file-name-transforms `((".*" ,autosaves t))))

;; Save files to disk automatically after 3 idle seconds, so the file on disk
;; always matches what you see (and outside edits, like Claude's, never conflict)
(setq auto-save-visited-interval 3)
(auto-save-visited-mode 1)

;; Encrypted files (name ending in .gpg, e.g. ~/org/journal.org.gpg): Emacs
;; decrypts on open and encrypts on every save (built in, EasyPG). Ask for the
;; GPG passphrase in the minibuffer: a Dock-launched Emacs has no terminal for
;; GPG's own password prompt, and no Mac prompt app (pinentry-mac) is installed.
(setq epg-pinentry-mode 'loopback)

;; Reload files automatically when something else changes them (like Claude)
(global-auto-revert-mode 1)

;;; Completion
;; Minibuffer (M-x, C-x b, C-x C-f, ...): the "Vertico stack".
;; Five small packages that each do one job and plug into Emacs's standard
;; completion, so every command that asks you to pick something benefits.

;; Remember minibuffer history across restarts, so recent picks sort first
(savehist-mode 1)

;; Vertico: shows candidates as a vertical list
(use-package vertico
  :ensure t
  :config
  (vertico-mode 1))

;; In file prompts, typing ~/ (or /) jumps there and clears the old path from view.
;; M-DEL deletes one whole folder from the path at a time.
(use-package vertico-directory
  :after vertico
  :hook (rfn-eshadow-update-overlay . vertico-directory-tidy)
  :bind (:map vertico-map
              ("M-DEL" . vertico-directory-delete-word)
              ("/" . my/minibuffer-slash)))

(defun my/minibuffer-slash ()
  "In a file prompt, typing / right after a / jumps to your home folder (~/)
instead of the root of the disk. Everywhere else / just types a slash."
  (interactive)
  (if (and minibuffer-completing-file-name
           (eq (char-before) ?/))
      (progn (delete-minibuffer-contents)
             (insert "~/"))
    (call-interactively #'self-insert-command)))

;; Orderless: type space-separated pieces in any order ("buf py")
(use-package orderless
  :ensure t
  :config
  (setq completion-styles '(orderless basic)
        ;; File paths: also allow "~/.e/i" to expand to ~/.emacs.d/init.el
        completion-category-overrides '((file (styles basic partial-completion)))))

;; Marginalia: notes beside each candidate (docstrings, file sizes, key bindings)
(use-package marginalia
  :ensure t
  :config
  (marginalia-mode 1))

;; Consult: smarter versions of common commands, with live preview
(use-package consult
  :ensure t
  :bind (("C-x b"   . consult-buffer)         ; buffers + recent files + bookmarks
         ("C-x p b" . consult-project-buffer) ; same, limited to this project
         ("M-y"     . consult-yank-pop)       ; browse everything you've copied
         ("M-g g"   . consult-goto-line)      ; go to line, with preview
         ("M-g i"   . consult-imenu)          ; jump to a function/heading in this file
         ("M-s l"   . consult-line)           ; search lines in this buffer
         ("M-s r"   . consult-ripgrep)        ; search text across the project
         ("M-s f"   . consult-fd)))           ; find files across the project

;; Recent files show up in consult-buffer
(recentf-mode 1)

;; Embark: C-. on any candidate (or thing at point) shows actions for it,
;; e.g. on a file: delete, rename, copy path; on a buffer: kill it
(use-package embark
  :ensure t
  :bind (("C-." . embark-act)))

;; Glue: lets Embark turn Consult search results into an editable buffer
(use-package embark-consult
  :ensure t
  :hook (embark-collect-mode . consult-preview-at-point-mode))

;; In-buffer: show the single best guess as gray "ghost text" while typing code.
;; TAB accepts it; keep typing to narrow it. No popup list.
(use-package completion-preview
  :hook (prog-mode . completion-preview-mode))

;;; Tabs
;; Hide the tab bar whenever only one tab is open
(setq tab-bar-show 1)

;; C-x t t: new tab (replaces other-tab-prefix, which is still reachable via M-x)
;; C-x t c: close the current tab (C-x t 0 still works too)
(keymap-global-set "C-x t t" #'tab-new)
(keymap-global-set "C-x t c" #'tab-close)

;; Left Cmd-1 ... Cmd-9: jump to that tab, like a browser
(dotimes (i 9)
  (let ((n (1+ i)))
    (keymap-global-set (format "s-%d" n)
                       (lambda () (interactive) (tab-bar-select-tab n)))))

;;; Activities: save and resume window layouts (per task, across restarts)
;; Arrange windows, then C-x C-a C-d to name it. Later C-x C-a C-a brings it back in its
;; own tab, even after quitting Emacs. State saves itself automatically.
(use-package activities
  :ensure t
  :demand t                         ; load at startup so saved activities are ready
  :config
  (activities-mode)                 ; auto-save activities when idle and on quit
  (require 'activities-tabs)
  (activities-tabs-mode)            ; each activity lives in its own tab
  :init
  ;; Keys: the package's recommended set under C-x C-a (free now that dape is off).
  ;; Keys ending in a C- key change which activities are open; the rest act on one.
  (setq edebug-inhibit-emacs-lisp-mode-bindings t)  ; keep Elisp's debugger off C-x C-a
  :bind (("C-x C-a C-d" . activities-define)        ; name the current layout
         ("C-x C-a C-a" . activities-resume)        ; bring one back (C-u: its default state)
         ("C-x C-a C-s" . activities-suspend)       ; save it and close its tab
         ("C-x C-a RET" . activities-switch)        ; jump to one that's already open
         ("C-x C-a g"   . activities-revert)        ; back to its default layout
         ("C-x C-a b"   . activities-switch-buffer) ; buffers belonging to this activity
         ("C-x C-a l"   . activities-list)          ; overview of all activities
         ("C-x C-a C-n" . activities-new)           ; new empty activity
         ("C-x C-a C-k" . activities-kill)))        ; forget its last state, close it

;;; Editing
;; Line numbers in code (the current line's number is highlighted by the theme)
(add-hook 'prog-mode-hook #'display-line-numbers-mode)

;; Dim windows you're not working in, so the active one stands out.
;; Works with any theme: it fades text toward the background (keeps pure black).
(use-package dimmer
  :ensure t
  :config
  (setq dimmer-fraction 0.35)              ; how much to fade (0 = none, 1 = invisible)
  (dimmer-configure-magit)                 ; don't dim Magit's popup menus
  (dimmer-configure-org)                   ; don't dim Org capture/agenda helpers
  (dimmer-mode 1))

;; Can repeat commands by just pressing the last character over and over
(repeat-mode 1)

;; When a line is wider than the window, break it at a space, not mid-word
(setq-default word-wrap t)

;;; Programming: tree-sitter
;; Tree-sitter modes parse code for accurate highlighting, indentation and
;; navigation. Emacs 31 can switch to them and build their grammars on its own.
;; setopt (not setq) so Emacs runs the setting's switch-over code.
(setopt treesit-enabled-modes t)               ; use the ts mode for every language that has one
(setopt treesit-auto-install-grammar 'always)  ; build missing grammars silently (into tree-sitter/)

;;; Programming: language servers
(use-package eglot
  :hook (python-base-mode . eglot-ensure) ; both python-mode and python-ts-mode
  :config
  ;; Python: Astral's ty (install once: uv tool install ty). It finds the
  ;; project's .venv and a src/ folder on its own.
  (add-to-list 'eglot-server-programs
               '((python-mode python-ts-mode) "ty" "server"))
  ;; ty: suggest only names already in scope (your code, your imports, builtins),
  ;; not every symbol in the .venv with an auto-added import line.
  (setq-default eglot-workspace-configuration
                '(:ty (:completions (:autoImport :json-false))))
  ;; C/C++: Apple's clangd (from the Command Line Tools), found via xcrun.
  ;; clangd learns your project from compile_commands.json; with CMake, configure with
  ;; -DCMAKE_EXPORT_COMPILE_COMMANDS=ON
  (add-to-list 'eglot-server-programs
               '((c-mode c-ts-mode c++-mode c++-ts-mode c-or-c++-ts-mode)
                 "xcrun" "clangd"))
  ;; No "format as you type" from any language server: clangd rewrote the line
  ;; around the cursor on every RET (in its own style), which kept fighting my
  ;; code. Emacs indents new lines itself; whole-file formatting stays on demand:
  ;; M-x eglot-format-buffer (C/C++ follows ~/.clang-format).
  (add-to-list 'eglot-ignored-server-capabilities :documentOnTypeFormattingProvider))

;; C/C++ indentation while typing (Emacs's own): 4 spaces, opening brace on the
;; same line ("k&r" style). Matches ~/.clang-format (4 spaces, braces attached),
;; so eglot-format-buffer and typing agree. Emacs's default was GNU, 2 spaces.
(with-eval-after-load 'c-ts-mode
  (setopt c-ts-mode-indent-style 'k&r
          c-ts-mode-indent-offset 4))

;; Indent C/C++ with spaces, never tab characters (Emacs's default mixes in tabs
;; 8 columns wide; clang-format would turn them back into spaces anyway).
(defun my/c-indent-with-spaces ()
  "Use spaces for indentation in this buffer."
  (setq-local indent-tabs-mode nil))
(add-hook 'c-ts-base-mode-hook #'my/c-indent-with-spaces)

;; Two C++ indent rules, put in front of Emacs's own:
;; 1. Namespace bodies are not indented (like ~/.clang-format / LLVM style):
;;    what's inside "namespace x { ... }" stays at the namespace line's column.
;; 2. Fix for Emacs 31: a class member after a blank line under "public:" was
;;    indented to column 0 (its fallback rule copies the previous line's indent
;;    and can't see past a blank line). Inside a class/struct body, every line
;;    except "}" and the access labels is one level deeper than the class line.
(defun my/cpp-fix-member-indent ()
  "Add my namespace and class-member indent rules in front of this buffer's C++ rules."
  (setq-local treesit-simple-indent-rules
              (mapcar (lambda (lang-rules)
                        (if (eq (car lang-rules) 'cpp)
                            (append
                             '(cpp
                               ((and (parent-is "\\`declaration_list\\'") (not (node-is "}")))
                                standalone-parent 0)
                               ;; (parent-is matches a pattern, so the names are anchored)
                               ((and (parent-is "\\`field_declaration_list\\'")
                                     (not (node-is "}"))
                                     (not (node-is "access_specifier")))
                                standalone-parent c-ts-mode-indent-offset))
                             (cdr lang-rules))
                          lang-rules))
                      treesit-simple-indent-rules)))
(add-hook 'c++-ts-mode-hook #'my/cpp-fix-member-indent)

;; Auto-close brackets in C/C++ (Emacs's built-in electric-pair, this buffer only):
;; typing ( [ { " also inserts the closing one after the cursor; typing the closer
;; yourself steps over it. RET between { and } puts the } on its own line with an
;; indented empty line in between. This also keeps the code parseable while you
;; type, so new lines indent correctly inside nested blocks.
(add-hook 'c-ts-base-mode-hook #'electric-pair-local-mode)

;; Start the language server automatically in C and C++ files
(add-hook 'c-ts-base-mode-hook #'eglot-ensure)
;; C/C++ completion is left at clangd's default: your code, headers you include,
;; plus the standard library and your project's other headers (accepting one of
;; those adds the #include line for you).

;;; Programming: formatting
;; Format code on demand only: M-x apheleia-format-buffer (Python: ruff).
;; Not on save, because auto-save-visited-mode saves every 3 seconds and would
;; reformat the code under your cursor while you type.
(use-package apheleia
  :ensure t
  :commands apheleia-format-buffer
  :config
  ;; Tell apheleia that Python buffers use ruff
  (setf (alist-get 'python-mode apheleia-mode-alist) 'ruff
        (alist-get 'python-ts-mode apheleia-mode-alist) 'ruff))

;;; Programming: Python
;; Python always runs in the project's uv .venv, never on the system (see lisp/python-venv.el)
(require 'python-venv)

;; Python string formatting: OFF (2026-11-09). It reflowed every docstring and mo.md
;; string on save and wrapped them while typing, which kept breaking marimo notebooks.
;; lisp/python-strings.el is kept; uncomment the line below to turn it back on.
;; (require 'python-strings)

;; Python TAB: smart indent on a line; shift right on a selection. C-TAB: shift left.
(defun my/python--shift (direction)
  "Shift the region, or the current line, one indent level in DIRECTION."
  (let ((beg (if (use-region-p) (region-beginning) (line-beginning-position)))
        (end (if (use-region-p) (region-end) (line-end-position))))
    (if (eq direction 'right)
        (python-indent-shift-right beg end)
      (python-indent-shift-left beg end))
    (setq deactivate-mark nil)))  ; keep the selection so you can press again

(defun my/python-tab ()
  "With a selection, shift it right one level. Otherwise, smart-indent the line."
  (interactive)
  (if (use-region-p)
      (my/python--shift 'right)
    (indent-for-tab-command)))    ; Python mode's normal smart TAB

(defun my/python-shift-left ()
  "Dedent the selected lines, or the current line, one level."
  (interactive)
  (my/python--shift 'left))

(with-eval-after-load 'python
  ;; Let repeated TAB presses cycle indent levels, as with the default TAB.
  (add-to-list 'python-indent-trigger-commands #'my/python-tab)
  (keymap-set python-base-mode-map "TAB" #'my/python-tab)
  (keymap-set python-base-mode-map "C-<tab>" #'my/python-shift-left))

;;; Programming: debugging (OFF: never used. Uncomment the block to turn it back on)
;; ;; dape: debugger UI (breakpoints, stepping, variables) for Python and later C++.
;; ;; Python: M-x dape, pick "debugpy". Needs debugpy in the project's venv
;; ;; (new projects get it automatically). Keys live under C-x C-a (dape's default).
;; (use-package dape
;;   :ensure t
;;   :config
;;   ;; Never debug with system Python: refuse in a Python buffer with no .venv
;;   (advice-add 'dape :before #'my/python-compile-needs-venv)
;;   ;; Click in the left margin of any code buffer to add/remove a breakpoint
;;   (dape-breakpoint-global-mode 1)
;;   ;; C/C++: use Apple's lldb-dap (Command Line Tools). M-x dape, pick "lldb-dap",
;;   ;; then set :program to your compiled binary.
;;   (let ((lldb-dap (string-trim (shell-command-to-string "xcrun -f lldb-dap 2>/dev/null"))))
;;     (when (file-executable-p lldb-dap)
;;       (setf (alist-get 'lldb-dap dape-configs)
;;             (plist-put (copy-sequence (alist-get 'lldb-dap dape-configs)) 'command lldb-dap)))))

;;; Programming: Julia
(use-package julia-mode
  :ensure t)

;; Language server (LanguageServer.jl, in eglot-jl's own environment).
;; First start can take minutes while Julia compiles it, hence the long timeout.
(use-package eglot-jl
  :ensure t
  :after eglot
  :config
  (eglot-jl-init))
(add-hook 'julia-mode-hook
          (lambda ()
            (setq-local eglot-connect-timeout 300)
            (eglot-ensure)))

;; julia-snail: module-aware Julia REPL in Ghostel. C-c C-z starts/jumps to it;
;; C-c C-c sends the current top-level form, C-c C-r the region, C-c C-k the file.
(use-package julia-snail
  :ensure t
  :hook (julia-mode . julia-snail-mode)
  :custom
  (julia-snail-terminal-type :ghostel)
  ;; --project: use the nearest Project.toml as the environment (Julia's .venv)
  (julia-snail-extra-args "--project")
  :config
  ;; Same rule as Python: never run in the global environment
  (advice-add 'julia-snail :before
              (lambda (&rest _)
                (unless (locate-dominating-file default-directory "Project.toml")
                  (user-error "No Project.toml here. Use M-x my/new-jl-project or create one first")))))

;; M-x my/new-py-project, my/new-cpp-project, my/new-jl-project: new project + local git repo
(require 'new-project)

;; C-c s: quick web search in eww (& in eww = open in a new Helium window)
(require 'web-search)

;; C-c r: run a project file in Ghostel (RET = main file, or type to pick another)
(require 'run)

;; marimo notebooks in marimo's browser editor: C-c m e (edit), C-c m r (read-only run)
(require 'marimo)

;;; Git
(use-package magit
  :ensure t)

;;; Terminal and AI
;; Ghostel: fast terminal built on Ghostty's engine. C-c t opens one.
;; (C-c + a letter is reserved for users, so this overrides nothing built in.)
;; First launch asks to download its native piece: answer yes (prebuilt download).
;; Modes: C-c C-t copy mode (freeze output to select text), C-c C-l line mode,
;;        C-c C-j back to normal.
(use-package ghostel
  :ensure t
  :bind ("C-c t" . ghostel))

;; agent-shell: chat with Claude Code (and other AI agents) in a normal Emacs
;; buffer, no terminal. Needs the adapter: npm install -g @agentclientprotocol/claude-agent-acp
;; Logs in with your existing Claude account (the package's default).
;; In the chat: RET sends, M-J new line, C-c C-c interrupts, C-c C-v picks the model.
(use-package agent-shell
  :ensure t
  :bind (("C-c a" . agent-shell-anthropic-start-claude-code)
         :map agent-shell-mode-map
         ("S-<return>" . newline))   ; Shift-Enter = new line, like the Claude app
  :config
  ;; Reopening a saved chat: redraw your first message and the last exchange,
  ;; so you can see what it was about and where you left off.
  (setq agent-shell-session-restore-verbosity 'first-last)
  ;; Hide the FUNDING section of the welcome text (keeps the help tip and news)
  (advice-add 'agent-shell-welcome-message :filter-return
              (lambda (text)
                (if-let* ((i (string-match "^ *FUNDING" text)))
                    (substring text 0 i)
                  text)))
  ;; Only create .agent-shell/transcripts once a chat actually has something to
  ;; save. (By default it's created the moment a chat starts, so a chat you
  ;; abandon or turn into a temp chat leaves an empty folder behind.)
  (setq agent-shell-transcript-file-path-function
        (lambda ()
          (expand-file-name (format-time-string "%F-%H-%M-%S.md")
                            (funcall agent-shell-dot-subdir-function "transcripts"))))
  ;; When the first line is written, create the folder the normal way
  ;; (which also tells git to ignore .agent-shell/).
  (advice-add 'agent-shell--ensure-transcript-file :before
              (lambda (&rest _)
                (when (and agent-shell--transcript-file
                           (not (file-exists-p agent-shell--transcript-file)))
                  (agent-shell--dot-subdir "transcripts")))))

   (setq agent-shell-header-style 'text)


;; gptel: send any text to an LLM from any buffer; the base for building
;; your own AI tools in elisp. Not set up with a model/API key yet (section 4).
(use-package gptel
  :ensure t)

;; Emacs help agent (C-c h)
(require 'help-agent)

;;; Life organization (Org)
;; Zen To Done system: captures, master list, MITs, views (see lisp/my-ztd.el).
;; Replaced the GTD setup (lisp/my-gtd.el) on 2026-12-01.
;; The earlier experiment (lisp/my-org.el) is no longer loaded.
(require 'my-ztd)

;; M-x my/math-session: start a mental-math session now (same as ctrl+alt+cmd+m).
;; It asks Hammerspoon (~/.hammerspoon/mathtrainer.lua) via a hammerspoon:// link.
(defun my/mental-math()
  "Start a TraderMath practice session through Hammerspoon."
  (interactive)
  ;; `open -g' passes the link to Hammerspoon without bringing it to the front;
  ;; the 0 means Emacs doesn't wait for it to finish.
  (call-process "open" nil 0 nil "-g" "hammerspoon://mathsession"))

;;; Prose
;; Center text in a comfortable column (prose files)
(defun my/olivetti-for-prose ()
  "Center prose (Org, Markdown, plain text), but not git commit messages."
  (unless (and buffer-file-name
               (string-match-p "\\(COMMIT_EDITMSG\\|MERGE_MSG\\|TAG_EDITMSG\\)\\'" buffer-file-name))
    (olivetti-mode 1)
    (when (derived-mode-p 'org-mode)
      (my/olivetti-fit-tables)
      (add-hook 'after-save-hook #'my/olivetti-fit-tables nil t))))

(defun my/olivetti-fit-tables ()
  "Widen olivetti's column just enough for this file's widest Org table.
Files without wide tables keep the normal width. Display only; the file is untouched."
  (when (bound-and-true-p olivetti-mode)
    (let ((normal (+ fill-column 2))      ; olivetti's usual width
          (widest 0))
      (save-excursion
        (goto-char (point-min))
        (while (re-search-forward "^[ \t]*|.*$" nil t)
          (setq widest (max widest (string-width (match-string 0))))))
      (setq-local olivetti-body-width (max normal (+ widest 2)))
      (olivetti-set-buffer-windows))))

(use-package olivetti
  :ensure t
  :hook (text-mode . my/olivetti-for-prose))   ; Org and Markdown are text modes too

;; Spell check, on demand only: M-x my/spellcheck walks through every misspelling
;; in the buffer (or the selected region) to fix or save it, then switches off again.
;; Needs: brew install enchant pkgconf
(use-package jinx
  :ensure t
  :defer t)

(defun my/spellcheck ()
  "Check spelling in this buffer (or region) once, then turn the checker off."
  (interactive)
  (require 'jinx)
  (unwind-protect
      (jinx-correct-all)
    (jinx-mode -1)))

;; Markdown editing (built on top of text mode)
(use-package markdown-mode
  :ensure t)

;;; Keyboard
;; Typing practice (M-x speed-type-text)
(use-package speed-type
  :ensure t
  ;; Center the practice text with olivetti, like prose files, so it's easier to read
  :hook (speed-type-mode . olivetti-mode))

;; Popup library (used by the Graphite cheatsheet)
(use-package posframe
  :ensure t)

;; Graphite layout popup
(require 'graphite-cheatsheet)


;; Remote Language Server
(with-eval-after-load 'tramp
  (add-to-list 'tramp-remote-path 'tramp-own-remote-path))


;; Swap keys for comfort
(define-key key-translation-map (kbd "C-SPC") (kbd "C-x"))
(define-key key-translation-map (kbd "C-x") (kbd "C-SPC"))
;; Ctrl+. acts as C-c (right middle finger, opposite hand from Ctrl), and Ctrl+c
;; acts as C-. (Embark), so both stay reachable. Docs that say "C-c" mean Ctrl+.
(define-key key-translation-map (kbd "C-.") (kbd "C-c"))
(define-key key-translation-map (kbd "C-c") (kbd "C-."))

;; Epub reading
(use-package nov
  :ensure t
  :mode ("\\.epub\\'" . nov-mode)
  :config
  ;; Wrap text cleanly at 80 characters for comfortable reading
  (setq nov-text-width 80)
  
  ;; Optional: customize the reading font without affecting your coding font
  (add-hook 'nov-mode-hook
            (lambda ()
              (face-remap-add-relative 'variable-pitch :family "Georgia" :height 1.15))))

;; PDF reading: pdf-tools draws sharp pages, searches inside the PDF (C-s) and
;; can highlight/annotate. It needs a small helper program (epdfinfo), built
;; once from source with Homebrew's poppler, pkgconf, autoconf, automake
;; (listed in Brewfile). Its keys only apply inside PDF buffers.
(use-package pdf-tools
  :ensure t
  ;; Open .pdf files in pdf-tools instead of the built-in DocView
  :mode ("\\.pdf\\'" . pdf-view-mode)
  :config
  ;; Start the helper program; build it without asking if it's missing.
  ;; Dependencies are installed by Brewfile, so don't let it run brew itself.
  (pdf-tools-install t t)
  ;; Continuous scrolling (pages flowing into each other) is OFF (2026-11-29).
  ;; pdf-tools' experimental "Continuous" mode turns C-v / M-v into one-line
  ;; scrolls instead of a screenful, and its backward scrolling has open bugs
  ;; (pdf-tools issues #364, #366). Pages now turn one at a time; C-v / M-v
  ;; scroll a screenful and continue onto the next/previous page.
  ;; To try it again in one PDF: M-x pdf-view-roll-minor-mode.
  ;; (add-hook 'pdf-view-mode-hook #'pdf-view-roll-minor-mode)
  ;; Zoom around the middle of the window sideways. By default pdf-tools keeps
  ;; the sideways scroll fixed while the page grows, so each zoom-in drifts to
  ;; the page's left edge. This wraps the zoom: it notes which spot of the page
  ;; is at the window's horizontal center, zooms, then scrolls sideways so the
  ;; same spot is centered again. Up/down is deliberately left alone: the top
  ;; stays put, so zooming in on a fresh PDF doesn't cut off the title.
  ;; Keys are unchanged: + and - both go through pdf-view-enlarge.
  (defun my/pdf-zoom-keep-center (zoom &rest args)
    "Run ZOOM (pdf-view-enlarge), keeping the same spot centered horizontally."
    (let* ((win (selected-window))
           (W (float (window-body-width win t)))   ; window width in pixels
           (cw (frame-char-width))                 ; sideways scroll counts in columns
           (old-w (float (car (pdf-view-image-size))))
           ;; x of the window's center on the page, in pixels (a page narrower
           ;; than the window is drawn centered, so its middle is the center)
           (cx (if (> old-w W) (+ (* (window-hscroll win) cw) (/ W 2)) (/ old-w 2))))
      (apply zoom args)
      ;; Read the new width from the size pdf-tools is about to draw, not from
      ;; the old image (in continuous mode the new page is drawn later).
      (let* ((new-w (float (car (pdf-view-desired-image-size nil win))))
             (r (/ new-w old-w))
             (hs (if (> new-w W) (max 0 (min (- new-w W) (- (* cx r) (/ W 2)))) 0)))
        (image-set-window-hscroll (round hs cw)))))
  (advice-add 'pdf-view-enlarge :around #'my/pdf-zoom-keep-center))
