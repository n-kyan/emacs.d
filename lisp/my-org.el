;;; my-org.el --- Minimal, ADHD-friendly life system in ~/org  -*- lexical-binding: t -*-

;; C-c c   capture a thought. Inside a project: goes to that project's notes.org
;;         (under "Captures"). Anywhere else: ~/org/captures.org.
;;         C-u C-c c always uses ~/org/captures.org. Type, then C-c C-c. Done.
;; C-c d   the home screen: greeting + date, focuses, captures with their age, this week
;;         (dated captures + Outlook events, Outlook ones highlighted).
;;         Opens by itself when Emacs starts, refreshes itself after captures,
;;         moves and deadlines. Press g on it to refresh by hand.
;;
;; In captures.org / focus.org:
;;   C-c C-w  move an item under one of your focuses
;;   C-c C-d  give an item a deadline (only when it really has a date)
;;   C-c .    give an item a date/time (an appointment); it shows under "This week"

(require 'org)
(require 'org-capture)
(require 'org-agenda)
(require 'project)

(setq org-directory (expand-file-name "~/org/"))
(defvar my/org-captures (expand-file-name "captures.org" org-directory))
(defvar my/org-focus (expand-file-name "focus.org" org-directory))
(defvar my/org-calendar (expand-file-name "calendar.org" org-directory)
  "Read-only copy of your Outlook calendar, rewritten by `my/calendar-sync'.")

;; Create the two files the first time
(unless (file-exists-p my/org-captures)
  (make-directory org-directory t)
  (with-temp-file my/org-captures
    (insert "#+title: Captures\n\n")))
(unless (file-exists-p my/org-focus)
  (with-temp-file my/org-focus
    (insert "#+title: Focus\n"
            "# 1-3 things you're focused on right now. Rename, add or delete freely.\n"
            "# Under each: loose notes and ideas, in any order. Not a to-do list.\n\n"
            "* Job search\n* Mental math\n* Résumé project\n")))
(unless (file-exists-p my/org-calendar)
  (with-temp-file my/org-calendar
    (insert "#+title: Calendar (imported; edits get overwritten)\n#+category: calendar\n")))

;; Only these files feed the home screen (project notes stay out of it)
(setq org-agenda-files (list my/org-captures my/org-focus my/org-calendar))

;;;; Capture

(defun my/org--capture-target (personal)
  "Where a capture goes: project notes.org, or captures.org if PERSONAL or no project."
  (let ((proj (and (not personal) (project-current))))
    (if proj
        (let ((notes (expand-file-name "notes.org" (project-root proj))))
          (unless (file-exists-p notes)        ; older projects: create it
            (with-temp-file notes
              (insert "#+title: "
                      (file-name-nondirectory (directory-file-name (project-root proj)))
                      " notes\n\n")))
          notes)
      my/org-captures)))

(defun my/capture (&optional personal)
  "Capture a thought with zero decisions. With C-u (PERSONAL), always to captures.org."
  (interactive "P")
  (let* ((file (my/org--capture-target personal))
         (org-capture-templates
          `(("c" "Capture" entry
             ,(if (equal file my/org-captures)
                  `(file ,file)
                `(file+headline ,file "Captures"))
             ;; CREATED lets the home screen show how old each item is
             "* %?\n:PROPERTIES:\n:CREATED: %U\n:END:\n"
             :empty-lines 0))))
    (org-capture nil "c")))

(keymap-global-set "C-c c" #'my/capture)

;;;; Home screen

(defun my/org-age ()
  "How long ago the current agenda item was captured, e.g. \"3d\"."
  (let ((created (org-entry-get (point) "CREATED")))
    (if (not created)
        "    "
      (let ((days (floor (/ (float-time (time-subtract nil (org-time-string-to-time created)))
                            86400))))
        (format "%3s " (if (= days 0) "new" (format "%dd" days)))))))

(setq org-agenda-custom-commands
      `(("h" "Home"
         ((tags "LEVEL=1"
                ((org-agenda-files (list ,my/org-focus))
                 (org-agenda-overriding-header "Focus")
                 (org-agenda-prefix-format "  ")))
          (tags "LEVEL=1"
                ((org-agenda-files (list ,my/org-captures))
                 (org-agenda-overriding-header "Captures (oldest first)")
                 (org-agenda-prefix-format "  %(my/org-age)")))
          (agenda ""
                  ((org-agenda-span 7)               ; today + the next 6 days
                   (org-agenda-start-day nil)
                   (org-agenda-start-on-weekday nil)  ; start today, not Monday
                   (org-agenda-show-all-dates nil)   ; hide empty days
                   (org-deadline-warning-days 7)
                   (org-agenda-use-time-grid nil)     ; no "8:00 ......" filler lines
                   (org-agenda-overriding-header "This week"))))
         ;; settings for the whole home screen
         ((org-agenda-remove-tags t)        ; hide tags like :RECURRING: (keeps the box narrow)
          (org-agenda-block-separator ?─)))))

;;;; Home screen header: greeting + big date

(defvar my/name "Kyan" "Name used in the greeting.")

(defconst my/big-glyphs
  '(
    (?0 " ██████╗ " "██╔═████╗" "██║██╔██║" "████╔╝██║" "╚██████╔╝" " ╚═════╝ ")
    (?1 " ██╗" "███║" "╚██║" " ██║" " ██║" " ╚═╝")
    (?2 "██████╗ " "╚════██╗" " █████╔╝" "██╔═══╝ " "███████╗" "╚══════╝")
    (?3 "██████╗ " "╚════██╗" " █████╔╝" " ╚═══██╗" "██████╔╝" "╚═════╝ ")
    (?4 "██╗  ██╗" "██║  ██║" "███████║" "╚════██║" "     ██║" "     ╚═╝")
    (?5 "███████╗" "██╔════╝" "███████╗" "╚════██║" "███████║" "╚══════╝")
    (?6 " ██████╗ " "██╔════╝ " "███████╗ " "██╔═══██╗" "╚██████╔╝" " ╚═════╝ ")
    (?7 "███████╗" "╚════██║" "    ██╔╝" "   ██╔╝ " "   ██║  " "   ╚═╝  ")
    (?8 " █████╗ " "██╔══██╗" "╚█████╔╝" "██╔══██╗" "╚█████╔╝" " ╚════╝ ")
    (?9 " █████╗ " "██╔══██╗" "╚██████║" " ╚═══██║" " █████╔╝" " ╚════╝ ")
    (?/ "    ██╗" "   ██╔╝" "  ██╔╝ " " ██╔╝  " "██╔╝   " "╚═╝    ")
    (?: "   " "██╗" "╚═╝" "██╗" "╚═╝" "   "))
  "6-row ANSI-art digits for the big date (from ~/org/scratch.org).")

(defun my/big-text (str)
  "STR (digits, / and :) drawn as a list of 6 lines of ANSI-art characters."
  (mapcar (lambda (row)
            (mapconcat (lambda (c) (nth (1+ row) (assq c my/big-glyphs))) str " "))
          '(0 1 2 3 4 5)))

;;;; Centering helpers

(defun my/center (str)
  "STR, centered in the window (works with any font and with images)."
  (concat (propertize " " 'display
                      `(space :align-to (- center (0.5 . (,(string-pixel-width str))))))
          str))

(defun my/home-banner-file (hour)
  "The banner image: light by day, inverted at night.
Uses the theme's schedule (`my/daytime-p'); HOUR is only a fallback
in case that isn't defined (6:00-16:59 = day)."
  (expand-file-name (if (if (fboundp 'my/daytime-p)
                            (my/daytime-p)
                          (and (>= hour 6) (< hour 17)))
                        "assets/banner-day.jpg"
                      "assets/banner-night.jpg")
                    user-emacs-directory))

(require 'svg)

(defvar my/home--frame-cache nil "(KEY . IMAGE) for the last framed banner drawn.")

(defun my/home-frame (file greeting maxh)
  "Cached `my/home-frame--draw': same picture, same size, same colors = reuse it.
MAXH is the tallest the image may be, in pixels."
  (let ((key (list file (substring-no-properties greeting) (frame-inner-width) maxh
                   (face-foreground 'default nil t) (face-background 'default nil t)
                   (face-foreground 'org-level-1 nil t))))
    (if (equal (car my/home--frame-cache) key)
        (let ((img (cdr my/home--frame-cache)))
          (concat (propertize " " 'display `(space :align-to (- center (0.5 . ,img))))
                  (propertize " " 'display img)
                  "\n"))
      (my/home-frame--draw file greeting key maxh))))

(defun my/home-frame--draw (file greeting key maxh)
  "FILE's image in a double-line frame, with a tab below it holding GREETING.
Drawn as one SVG picture (image + lines + text), so the image stays whole:

  ╔══════════════════╗
  ║      image       ║
  ╚═════╦══════╦═════╝
        ║ hi!  ║
        ╚══════╝"
  (let* (;; same size as the plain banner: at most 80% wide, 40% tall
         (size (image-size (create-image file nil nil
                                         :max-width (floor (* 0.8 (frame-inner-width)))
                                         :max-height maxh)
                           t))
         (w (car size)) (h (cdr size))
         (cw (frame-char-width)) (ch (frame-char-height))
         (m (* 2 cw))                     ; room around the image for the frame
         (c (/ m 2.0))                    ; frame center line
         (d (max 1.5 (/ cw 5.0)))         ; half the gap between the two lines (═)
         (sw (max 1.0 (/ cw 8.0)))        ; line thickness
         (fg (face-foreground 'default nil t))
         (tfg (or (face-foreground 'org-level-1 nil t) fg))
         (bg (face-background 'default nil t))
         (fw (+ w (* 2 m)))               ; frame width
         (fh (+ h (* 2 m)))               ; frame height
         (text-w (* (string-width greeting) cw))
         (tab-w (+ text-w (* 4 cw)))
         (xl (- (/ fw 2.0) (/ tab-w 2.0))) ; tab's left and right center lines
         (xr (+ (/ fw 2.0) (/ tab-w 2.0)))
         (top (+ (- fh c) d))             ; where the tab's lines start (frame's lower line)
         (tab-h (* 2 ch))
         (yb (+ (- fh c) tab-h))          ; tab's bottom center line
         (svg (svg-create fw (+ yb c 2)))
         (line `(:stroke-color ,fg :stroke-width ,sw :fill "none")))
    (svg-rectangle svg 0 0 fw (+ yb c 2) :fill bg)
    (svg-embed svg file "image/jpeg" nil :x m :y m :width w :height h)
    ;; main frame: two rectangles = double line
    (apply #'svg-rectangle svg (- c d) (- c d) (- fw (* 2 (- c d))) (- fh (* 2 (- c d))) line)
    (apply #'svg-rectangle svg (+ c d) (+ c d) (- fw (* 2 (+ c d))) (- fh (* 2 (+ c d))) line)
    ;; tab: hangs from the frame's bottom edge (the two ╦ joints)
    (apply #'svg-path svg `((moveto ((,(- xl d) . ,top)))
                            (lineto ((,(- xl d) . ,(+ yb d)) (,(+ xr d) . ,(+ yb d)) (,(+ xr d) . ,top))))
           line)
    (apply #'svg-path svg `((moveto ((,(+ xl d) . ,top)))
                            (lineto ((,(+ xl d) . ,(- yb d)) (,(- xr d) . ,(- yb d)) (,(- xr d) . ,top))))
           line)
    ;; greeting, centered in the tab
    (svg-text svg (substring-no-properties greeting)
              :x (/ fw 2.0) :y (/ (+ top (- yb d)) 2.0)
              :text-anchor "middle" :dominant-baseline "middle"
              :font-family "IBM Plex Mono" :font-weight "bold"
              :font-size (/ cw 0.6) :fill tfg)
    (let ((img (svg-image svg)))
      (setq my/home--frame-cache (cons key img))
      (concat (propertize " " 'display `(space :align-to (- center (0.5 . ,img))))
              (propertize " " 'display img)
              "\n"))))

(defun my/home-header (body-lines)
  "Framed banner with the greeting in a tab below it, then the big date.
BODY-LINES is how many lines the sections below take, so the banner can
shrink to leave room for them and the whole screen fits without scrolling."
  (let* ((hour (decoded-time-hour (decode-time)))
         (ch (frame-char-height))
         (win (get-buffer-window (current-buffer) t))
         (screen (if win (window-body-height win t) (- (frame-inner-height) (* 3 ch))))
         ;; everything except the image: date (8 lines), blank lines (4),
         ;; frame + greeting tab (about 4 lines), plus the sections
         (room (- screen (* (+ body-lines 18) ch)))   ; 18 = header lines + a little slack
         (maxh (max (* 6 ch) (min (floor (* 0.4 screen)) room)))
         (file (my/home-banner-file hour))
         (greeting (propertize
                    (format "%s, %s."
                            (cond ((< hour 5) "Up late") ((< hour 12) "Good morning")
                                  ((< hour 17) "Good afternoon") (t "Good evening"))
                            my/name)
                    'face 'org-level-1)))
    (concat "\n"
            (if (and (display-images-p) (file-exists-p file) (image-type-available-p 'svg))
                (my/home-frame file greeting maxh)
              ;; no SVG support: plain centered image, greeting below
              (concat (if (and (display-images-p) (file-exists-p file))
                          (let* ((img (create-image file nil nil
                                                    :max-width (floor (* 0.8 (frame-inner-width)))
                                                    :max-height maxh)))
                            (concat (propertize " " 'display `(space :align-to (- center (0.5 . ,img))))
                                    (propertize " " 'display img) "\n\n"))
                        "")
                      (my/center greeting) "\n"))
            "\n"
            (mapconcat (lambda (line) (my/center (propertize line 'face '(:inherit org-date :underline nil))))
                       (my/big-text (format-time-string "%m/%d")) "\n")
            "\n" (my/center (propertize (format-time-string "%A, %B %-d %Y") 'face 'shadow))
            "\n\n")))

;; Outlook events stand out from the ones you captured yourself
(defface my/outlook-event '((t :inherit (bold font-lock-keyword-face)))
  "Face for imported Outlook events on the home screen.")

(defvar my/home--cols nil "Window width (columns) the home screen was last drawn for.")

(defun my/home--width ()
  "Columns available to the home screen: its window if visible, else the frame."
  (let ((win (get-buffer-window (current-buffer) t)))
    (if win (window-body-width win) (frame-width))))

(defun my/home-box ()
  "Full-width rules above, between and below the sections (text stays left)."
  (let* ((cols (my/home--width))
         (rule-re "^[─=]+$")
         (rule (propertize (make-string (max 10 (1- cols)) ?─) 'face 'shadow)))
    (setq my/home--cols cols)
    ;; block separators -> full-width rules
    (save-excursion
      (goto-char (point-min))
      (while (re-search-forward rule-re nil t)
        (replace-match rule t t)))
    ;; top and bottom
    (goto-char (point-min)) (insert rule "\n")
    (goto-char (point-max)) (unless (bolp) (insert "\n")) (insert rule)))

;; If the home screen's window changes size (e.g. Emacs going fullscreen right
;; after startup), redraw it once for the new size.
(defvar my/home--resize-timer nil)
(defun my/home--maybe-redraw (&rest _)
  "Redraw the home screen if its window is a different width than it was drawn for."
  (let* ((buf (seq-find (lambda (b)
                          (with-current-buffer b
                            (and (derived-mode-p 'org-agenda-mode)
                                 (equal (bound-and-true-p org-agenda-name) "Home"))))
                        (buffer-list)))
         (win (and buf (get-buffer-window buf t))))
    (when (and win (not (equal (window-body-width win) my/home--cols)))
      (when (timerp my/home--resize-timer) (cancel-timer my/home--resize-timer))
      (setq my/home--resize-timer
            (run-with-idle-timer 0.15 nil
                                 (lambda ()
                                   (when (window-live-p win)
                                     (with-selected-window win
                                       (my/home--build)))))))))
(add-hook 'window-size-change-functions #'my/home--maybe-redraw)

(defun my/home-decorate ()
  "Color Outlook events, box the sections, add the header. Home screen only."
  (when (equal (bound-and-true-p org-agenda-name) "Home")
    (let ((inhibit-read-only t)
          (cal (file-truename my/org-calendar)))
      (save-excursion
        (goto-char (point-min))
        (while (not (eobp))
          (let ((m (get-text-property (point) 'org-marker)))
            (when (and m (marker-buffer m)
                       (equal (file-truename (or (buffer-file-name (marker-buffer m)) ""))
                              cal))
              (add-face-text-property (line-beginning-position) (line-end-position)
                                      'my/outlook-event)))
          (forward-line 1))
        (my/home-box)
        (let ((body-lines (count-lines (point-min) (point-max))))
          (goto-char (point-min))
          (insert (my/home-header body-lines)))))))
(add-hook 'org-agenda-finalize-hook #'my/home-decorate)

;;;; Outlook calendar import (one-way, read-only)

;; Your calendars' private ICS links go in this file, one per line (not in git).
;; All of them are merged into one calendar. Lines starting with # are ignored.
(defvar my/calendar-url-file (expand-file-name "~/.config/outlook-calendar-url"))

(defun my/calendar-sync ()
  "Download the Outlook calendar and rewrite calendar.org (in the background)."
  (interactive)
  (when (and (file-exists-p my/calendar-url-file)
             (not (get-process "calendar-sync")))     ; one at a time
    (let* ((urls (seq-filter (lambda (l) (not (or (string-empty-p l) (string-prefix-p "#" l))))
                             (mapcar #'string-trim
                                     (split-string (with-temp-buffer
                                                     (insert-file-contents my/calendar-url-file)
                                                     (buffer-string))
                                                   "\n"))))
           (tmp (make-temp-file "calendars" t))   ; a scratch folder
           (header "#+title: Calendar (imported; edits get overwritten)")
           (cal (shell-quote-argument my/org-calendar))
           ;; Each account: download -> convert. Any failure stops everything, so a
           ;; broken link never wipes events; calendar.org keeps its last good copy.
           (fetch (mapconcat
                   (lambda (i)
                     (format "curl -sfL %s -o %s/%d.ics && ical2orgpy -d 60 %s/%d.ics %s/%d.org"
                             (shell-quote-argument (nth i urls)) tmp i tmp i tmp i))
                   (number-sequence 0 (1- (length urls))) " && "))
           ;; Merge all accounts into one file; replace calendar.org only if
           ;; something changed (exit 3 = nothing new, so no redraw)
           (cmd (format "%s && { echo %s; echo '#+category: calendar'; cat %s/*.org; } > %s/all && if cmp -s %s/all %s; then exit 3; else mv %s/all %s; fi"
                        (if (string-empty-p fetch) "true" fetch)
                        (shell-quote-argument header) tmp tmp tmp cal tmp cal)))
      (make-process
       :name "calendar-sync" :command (list shell-file-name "-c" cmd) :noquery t
       :sentinel (lambda (proc _)
                   (when (memq (process-status proc) '(exit signal))
                     (pcase (process-exit-status proc)
                       (0 (when-let* ((buf (find-buffer-visiting my/org-calendar)))
                            (with-current-buffer buf (revert-buffer t t t)))
                          (my/home-refresh))          ; only redraw when events changed
                       (3 nil)                        ; unchanged: leave the screen alone
                       (_ (message "Calendar sync failed (check the links in %s)"
                                   my/calendar-url-file)))))))))

;; Sync only when you'd actually look: opening the home screen (C-c d, startup)
;; and after a capture. It runs in the background; the home screen redraws when done.
(add-hook 'org-capture-after-finalize-hook #'my/calendar-sync)

(defun my/home--build ()
  "Build the home screen in the selected window, showing only the finished result."
  (let ((inhibit-redisplay t)                       ; no half-drawn frames
        (org-agenda-window-setup 'current-window))  ; don't split, then un-split
    (org-agenda nil "h"))
  (goto-char (point-min)))

(defun my/home--buffer ()
  "The home screen buffer, or nil."
  (seq-find (lambda (b)
              (with-current-buffer b
                (and (derived-mode-p 'org-agenda-mode)
                     (equal (bound-and-true-p org-agenda-name) "Home"))))
            (buffer-list)))

(defun my/home--showing-p ()
  "Non-nil if the home screen is visible in the current tab."
  (let ((buf (my/home--buffer)))
    (and buf (get-buffer-window buf))))

(defun my/home--find-tab ()
  "Switch to the tab that still shows the home screen and return t, or return nil.
A tab named \"home\" that you've since used for other things loses the name."
  (let ((inhibit-redisplay t)
        (start (1+ (tab-bar--current-tab-index))))
    (catch 'found
      (dolist (tab (funcall tab-bar-tabs-function))
        (when (equal (alist-get 'name tab) "home")
          (tab-bar-select-tab-by-name "home")
          (if (my/home--showing-p)
              (throw 'found t)
            (tab-bar-rename-tab "")              ; repurposed: back to a normal tab
            (tab-bar-select-tab start))))
      nil)))

(defun my/home ()
  "Show the home screen in its own tab, so your other windows stay as they are."
  (interactive)
  (cond ((my/home--showing-p))                     ; already looking at it: just refresh
        ((my/home--find-tab))                      ; it's in another tab: go there
        ((called-interactively-p 'any)             ; otherwise C-c d makes a new tab
         (tab-bar-new-tab) (tab-bar-rename-tab "home"))
        (t (tab-bar-rename-tab "home")))           ; at startup: the first tab is home
  (delete-other-windows)
  (my/home--build)
  (my/calendar-sync)                               ; fetch Outlook in the background
  (current-buffer))

(keymap-global-set "C-c d" #'my/home)

(setq initial-buffer-choice #'my/home)

;; The home screen is a generated snapshot, not a file, so auto-revert can't
;; refresh it. Rebuild it after anything that changes what it shows.
(defun my/home-refresh (&rest _)
  "Rebuild the home screen if it's open."
  (when (seq-some (lambda (buf)
                    (with-current-buffer buf
                      (and (derived-mode-p 'org-agenda-mode)
                           (equal (bound-and-true-p org-agenda-name) "Home"))))
                  (buffer-list))
    ;; Build it fresh (re-reads every file), without moving your windows or cursor
    (save-window-excursion
      (save-current-buffer
        (my/home--build)))))
(add-hook 'org-capture-after-finalize-hook #'my/home-refresh)
(advice-add 'org-refile :after #'my/home-refresh)
(advice-add 'org-deadline :after #'my/home-refresh)

;;;; Moving and deadlines

;; C-c C-w offers your focuses as destinations
(setq org-refile-targets `((,my/org-focus :maxlevel . 1))
      org-refile-use-outline-path nil)

;; Save files after moving things around
(advice-add 'org-refile :after (lambda (&rest _) (org-save-all-org-buffers)))

(provide 'my-org)
;;; my-org.el ends here
