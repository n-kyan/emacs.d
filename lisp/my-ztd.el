;;; my-ztd.el --- Zen To Done in Org: captures, master list, MITs  -*- lexical-binding: t -*-

;; The system follows Leo Babauta's Zen To Done (ZTD), adopted as "Minimal ZTD"
;; (collect, process, plan, do) plus habit 6 (organize); more habits get added
;; one at a time. Book: ~/Documents/org-system-sources/zen_to_done.txt
;;
;; Storage (all flat in ~/org/):
;;   captures.org       everything you capture lands here, unprocessed (ZTD: inbox)
;;   tasks.org          every single task I've decided to do (ZTD's Master To-do List
;;                      is the "l" view: these plus the projects' current steps)
;;   idea_bank.org      ideas I might act on someday (project ideas...) and quotes
;;   life_goals.org     my yearly and life goals (I write it; AI never edits it)
;;   routines.org       my daily routines, as a written commitment
;;   system_manual.org  one page describing the system (C-c o g)
;;   projects.org       my active projects: one link each to the project's notes.org
;;
;; Projects live in their own folders, ~/Projects/<name>/notes.org (or a code project's
;; folder, which also has a notes.org). Their tasks show in the views, read live.
;; MITs (Most Important Tasks) are Org priorities: A = today's 1-3, B = this week's.

(require 'org)
(require 'org-agenda)

;;;; Files

;; ~/org/ is Org's own default home for your files
(setq org-directory (expand-file-name "~/org/"))

(defun my/ztd-file (name)
  "Full path of NAME inside `org-directory'."
  (expand-file-name name org-directory))

(defvar my/ztd-captures  (my/ztd-file "captures.org"))
(defvar my/ztd-tasks     (my/ztd-file "tasks.org"))
(defvar my/ztd-ideas     (my/ztd-file "idea_bank.org"))
(defvar my/ztd-projects  (my/ztd-file "projects.org"))

;; Folder for projects that aren't code (code projects stay in ~/code)
(defvar my/ztd-projects-dir (expand-file-name "~/Projects/"))

;; On a fresh machine, create the files with a title. Existing files are never touched.
(dolist (spec `((,my/ztd-captures  "Captures")
                (,my/ztd-tasks     "Tasks")
                (,my/ztd-ideas     "Idea bank")
                (,my/ztd-projects  "Projects")))
  (pcase-let ((`(,file ,title) spec))
    (unless (file-exists-p file)
      (make-directory org-directory t)
      (with-temp-file file
        (insert "#+title: " title "\n\n")))))
(make-directory my/ztd-projects-dir t)

;;;; Task states

;; TODO   = can be done now; shows in the master list (and as an MIT if marked).
;; QUEUED = a later step of a project, waiting its turn; shows in no view.
;; DONE   = finished.
;; Finishing a project step: mark it DONE, then switch the next one to TODO.
;; Letters in () are the keys in the C-c C-t menu.
(setq org-todo-keywords '((sequence "TODO(t)" "QUEUED(q)" "|" "DONE(d)")))

;; Pick a state from a one-key menu instead of cycling through them all
(setq org-use-fast-todo-selection 'expert)

;; Record when a task was finished (a timestamp in the item)
(setq org-log-done 'time)

;; Keep those notes and timestamps in a folded LOGBOOK drawer, out of the way
(setq org-log-into-drawer t)

;;;; Collect (C-c c)

;; One template: straight into captures.org as a plain heading. Nothing is decided
;; at capture time; deciding is the "process" habit. %i = text you had selected.
(setq org-capture-templates
      `(("c" "Capture" entry (file ,my/ztd-captures) "* %?\n%i" :empty-lines 0)))

(defun my/ztd-capture ()
  "Capture to captures.org with no menu (ZTD: capture must be quick)."
  (interactive)
  (org-capture nil "c"))

;; C-c c is the key Org's manual suggests for capture (C-c + letter = user keys)
(keymap-global-set "C-c c" #'my/ztd-capture)

;;;; Which files the views read

;; Captures (to show what's left to process), tasks.org, and the notes.org
;; of every active project (the ones linked from projects.org). They're read live
;; each time a view opens, not copied: one copy of each task, so marking it DONE
;; anywhere is the only change needed. (Measured: 50 projects build in ~0.3 s.)
;; The idea bank is left out: ideas aren't tasks (C-c o s still searches it).

(defun my/ztd-project-files ()
  "The notes.org files linked from projects.org that exist (the active projects)."
  (when (file-exists-p my/ztd-projects)
    (with-temp-buffer
      (insert-file-contents my/ztd-projects)
      (let (files)
        ;; every [[file:...]] link; a "::search" part after the file name is dropped
        (while (re-search-forward "\\[\\[file:\\([^]]+\\)\\]" nil t)
          (let ((f (expand-file-name (car (split-string (match-string 1) "::"))
                                     (file-name-directory my/ztd-projects))))
            (when (file-exists-p f) (push f files))))
        (nreverse (delete-dups files))))))

(defun my/ztd-update-files (&rest _)
  "Point the views (and C-c o s) at the base files plus the active projects."
  (setq org-agenda-files (append (list my/ztd-captures my/ztd-tasks)
                                 (my/ztd-project-files)))
  ;; C-c o s (the agenda menu's built-in search) also searches every other Org
  ;; file in ~/org (idea bank, life goals, routines, manual...) and the archives,
  ;; so "where did I put that?" has one answer.
  (setq org-agenda-text-search-extra-files
        (cons 'agenda-archives
              ;; files already in org-agenda-files are searched anyway; skip them
              (seq-remove (lambda (f) (member f org-agenda-files))
                          (directory-files org-directory t "\\`[^.#].*\\.org\\'")))))

;; Set them now, and again each time C-c o opens (so a project added or removed
;; in projects.org counts at once).
(my/ztd-update-files)
(advice-add 'org-agenda :before #'my/ztd-update-files)

;; In the views, a project's tasks start with its folder name ("cu-boulder-...: ");
;; everything else (tasks.org, captures, calendar items) gets no label, since the
;; file name would only be noise. Org evaluates %(...) in each item's own buffer.
(defun my/ztd-agenda-label ()
  "The project's folder name and \": \" for items from a notes.org, else \"\"."
  (if (and buffer-file-name
           (equal (file-name-nondirectory buffer-file-name) "notes.org"))
      (concat (file-name-nondirectory
               (directory-file-name (file-name-directory buffer-file-name)))
              ": ")
    ""))

;; Org's default prefixes with the file-name part (%c) replaced by that label.
;; Calendar lines keep their time column (%?-12t) and scheduled/deadline note (%s).
(setq org-agenda-prefix-format
      '((agenda . "  %(my/ztd-agenda-label)%?-12t% s")
        (todo   . "  %(my/ztd-agenda-label)")
        (tags   . "  %(my/ztd-agenda-label)")
        (search . "  %(my/ztd-agenda-label)")))

;;;; Process: moving items out of captures (C-c C-w, or w at the start of a heading)

;; The places to file into, shown like folders. At first only three:
;;   Tasks/       tasks.org (the item goes at the end and becomes TODO)
;;   Idea bank/   the idea bank; TAB or "/" shows its groups (Quotes, ...)
;;   Projects/    RET = make the item a NEW project; TAB or "/" shows the
;;                existing projects, and picking one files the item into it:
;;                with a state (TODO/QUEUED) under "* Tasks", without under "* Notes".
;; Org builds its list from org-refile-targets; this replaces that list with
;; exactly these entries (name file regexp position).

(defun my/ztd--heading-target (prefix file heading)
  "Refile target for top-level HEADING in FILE, shown as PREFIX/HEADING."
  (with-current-buffer (find-file-noselect file)
    (org-with-wide-buffer
     (goto-char (point-min))
     (when (re-search-forward
            (format org-complex-heading-regexp-format (regexp-quote heading)) nil t)
       (list (concat prefix "/" heading) file
             (format org-complex-heading-regexp-format (regexp-quote heading))
             (line-beginning-position))))))

(defun my/ztd--idea-groups ()
  "Top-level headings of the idea bank that have items under them (its groups)."
  (with-current-buffer (find-file-noselect my/ztd-ideas)
    (org-with-wide-buffer
     (let (groups)
       (goto-char (point-min))
       (while (re-search-forward "^\\* " nil t)
         (when (save-excursion (org-goto-first-child))
           (push (org-get-heading t t t t) groups)))
       (nreverse groups)))))

(defun my/ztd-refile-targets (&rest _)
  "The refile places: Tasks, Idea bank (+ groups), Projects (+ each project)."
  (append
   (list (list "Tasks" my/ztd-tasks nil nil)
         (list "Idea bank" my/ztd-ideas nil nil))
   (delq nil (mapcar (lambda (h) (my/ztd--heading-target "Idea bank" my/ztd-ideas h))
                     (my/ztd--idea-groups)))
   (list (list "Projects" my/ztd-projects nil nil))
   (mapcar (lambda (f)
             (list (concat "Projects/" (my/ztd--project-name f)) f nil nil))
           (my/ztd-project-files))))
(advice-add 'org-refile-get-targets :override #'my/ztd-refile-targets)

;; Names are paths ("Projects/youtube"); pick a whole path, never type new ones.
(setq org-refile-use-outline-path 'title
      org-outline-path-complete-in-steps t
      org-refile-allow-creating-parent-nodes nil)

;; Step-by-step completion, like browsing folders: only one level is listed at a
;; time; TAB (or typing "/") on Idea bank/ or Projects/ opens it. Replaces Org's
;; own step completion, which lists "Idea bank" and "Idea bank/" separately.
(defun my/ztd--refile-completing-read (prompt collection &rest args)
  "Read a refile path from COLLECTION one level at a time (PROMPT, ARGS as usual)."
  (let ((paths (mapcar #'car collection)))   ; Org adds a trailing "/" to each
    (apply
     #'completing-read prompt
     (lambda (string pred action)
       (let* ((dir (if (string-match "\\`.*/" string) (match-string 0 string) ""))
              ;; this level's entries, relative to DIR ("Projects/" -> "youtube/")
              (level (delq nil
                           (mapcar (lambda (p)
                                     (when (string-prefix-p dir p)
                                       (let ((rest (substring p (length dir))))
                                         (and (not (string-empty-p rest))
                                              (not (string-search
                                                    "/" (substring rest 0 -1)))
                                              rest))))
                                   paths))))
         (cond
          ((eq (car-safe action) 'boundaries)
           `(boundaries ,(length dir)
                        . ,(or (string-search "/" (cdr action)) (length (cdr action)))))
          ((eq action 'metadata) nil)
          ((eq action 'lambda) (and (member string paths) t))
          ((null action)
           (let ((r (try-completion (substring string (length dir)) level pred)))
             (if (stringp r) (concat dir r) r)))
          (t (all-completions (substring string (length dir)) level pred)))))
     args)))
(advice-add 'org-olpath-completing-read :override #'my/ztd--refile-completing-read)

;; After the place is picked (Org's org-refile-get-location returns it):
;; - a project: file under "* Tasks" if the item has a state, else "* Notes";
;; - "Projects" itself: make the item a new project instead of moving it.
(defun my/ztd--route-refile (rfloc)
  "Adjust RFLOC (name file regexp pos) for project targets."
  (let ((file (nth 1 rfloc)))
    (cond
     ((and file (file-equal-p file my/ztd-projects))
      (my/ztd--create-project (my/ztd--item-marker))
      (throw 'my/ztd-project-made nil))
     ((and file (null (nth 3 rfloc))
           (equal (file-name-nondirectory file) "notes.org"))
      (let ((state (org-with-point-at (my/ztd--item-marker) (org-get-todo-state))))
        (or (my/ztd--heading-target (car rfloc) file (if state "Tasks" "Notes"))
            rfloc)))
     (t rfloc))))
(advice-add 'org-refile-get-location :filter-return #'my/ztd--route-refile)

(defun my/ztd--item-marker ()
  "Marker of the item being refiled: the view line's item, or the heading at point."
  (if (derived-mode-p 'org-agenda-mode)
      (or (org-get-at-bol 'org-marker) (user-error "No item on this line"))
    (save-excursion (org-back-to-heading t) (point-marker))))

;; Making a new project ends the refile early (nothing is left to move), so
;; Org's refile commands are wrapped to catch that.
(defun my/ztd--catch-new-project (orig &rest args)
  "Run ORIG with ARGS; stop quietly once a new project was made instead."
  (catch 'my/ztd-project-made (apply orig args)))
(advice-add 'org-refile :around #'my/ztd--catch-new-project)
(advice-add 'org-agenda-refile :around #'my/ztd--catch-new-project)

;; ZTD's "defer": a task you'll do later goes on the list. So anything refiled
;; into tasks.org without a state becomes TODO by itself (one less keypress) and
;; shows in the views. Uses Org's own "just after a refile" hook.
(defun my/ztd-todo-after-refile ()
  "Make an item just refiled into tasks.org a TODO if it has no state."
  (when (and buffer-file-name
             (file-equal-p buffer-file-name my/ztd-tasks)
             (not (org-get-todo-state)))
    (org-todo "TODO")))
(add-hook 'org-after-refile-insert-hook #'my/ztd-todo-after-refile)

;;;; New projects (made by refiling an item to "Projects")

;; The item becomes the project: ~/Projects/<name>/ with a notes.org ("Goal:",
;; * Tasks, * Notes), a link in projects.org, and the item itself is removed
;; (it goes to the kill ring, so C-y could paste it back). The notes open at Goal.

(defun my/ztd--slug (text)
  "TEXT as a folder name in my convention: lowercase words joined by hyphens."
  (string-trim (replace-regexp-in-string "[^a-z0-9]+" "-" (downcase text)) "-+" "-+"))

(defun my/ztd--project-name (notes)
  "The project's name: the folder that holds NOTES (its notes.org)."
  (file-name-nondirectory (directory-file-name (file-name-directory notes))))

(defun my/ztd--create-project (marker)
  "Make the item at MARKER into a project: folder, notes.org, link; remove the item."
  (let* ((view (and (derived-mode-p 'org-agenda-mode) (current-buffer)))
         (title (org-with-point-at marker (org-get-heading t t t t)))
         (name (read-string "New project, folder name: " (my/ztd--slug title)))
         (dir (expand-file-name name my/ztd-projects-dir))
         (notes (expand-file-name "notes.org" dir)))
    (when (file-exists-p dir)
      (user-error "%s already exists" (abbreviate-file-name dir)))
    (make-directory dir t)
    (with-temp-file notes
      (insert "#+title: " title "\n\nGoal: \n\n* Tasks\n* Notes\n"))
    ;; List it in projects.org (a "~/..." link, so it still works on another Mac)
    (with-current-buffer (find-file-noselect my/ztd-projects)
      (goto-char (point-max))
      (unless (bolp) (insert "\n"))
      (insert "* " (org-link-make-string (concat "file:" (abbreviate-file-name notes)) name)
              "\n")
      (save-buffer))
    ;; Remove the item: the project takes its place
    (org-with-point-at marker
      (org-cut-subtree)
      (save-buffer))
    (my/ztd-update-files)
    (when (buffer-live-p view)
      (with-current-buffer view (org-agenda-redo)))
    (pop-to-buffer-same-window (find-file-noselect notes))
    (goto-char (point-min))
    (re-search-forward "^Goal: ")
    (message "Project created; the item was removed (C-y would paste it back). Write the goal.")))

;;;; Searching and linking

;; C-c l remembers a link to where you are (a file in Dired, a page in eww, a
;; heading, a line of code); C-c C-l then inserts it.
;; C-c l is the key the Org manual suggests (C-c + letter = user keys; it was free).
(keymap-global-set "C-c l" #'org-store-link)

;; RET on a link opens it (same as C-c C-o or a click); elsewhere RET still
;; starts a new line. Trade-off: RET can't split a line while on a link.
(setq org-return-follows-link t)

;; Links to PDFs open inside Emacs (pdf-tools) instead of in the Mac's Preview,
;; so I can split the window and take notes beside them. Org's default sends
;; .pdf links to the system app; this changes only that entry.
(with-eval-after-load 'org
  (setf (alist-get "\\.pdf\\'" org-file-apps nil nil #'equal) 'emacs))

;;;; Dates: C-c . on a heading puts the date under it

;; C-c . (org-timestamp) normally types the date wherever the cursor is, so on a
;; heading's * it lands in front of the star. With the cursor on a heading line,
;; this puts the plain date on its own line under the heading instead (after any
;; SCHEDULED/DEADLINE line and properties), like C-c C-d and C-c C-s do; if that
;; line already holds a date, C-c . changes it. The cursor stays put, so w (refile)
;; works right after. In body text or on an existing date, C-c . works as before.
;; A superset of Org's own command (same job), at my request.
(defun my/ztd--plain-date-line-p ()
  "Non-nil if the current line holds only a plain <...> timestamp."
  (looking-at-p "[ \t]*<[^>\n]+>[ \t]*$"))

(defun my/ztd--timestamp-under-heading (orig &rest args)
  "Around `org-timestamp' (ORIG, ARGS): on a heading, date the entry under it."
  (if (and (derived-mode-p 'org-mode)
           (org-at-heading-p)
           (not (org-at-timestamp-p 'lax)))
      (save-excursion
        (org-end-of-meta-data)            ; past planning line and properties
        (cond ((my/ztd--plain-date-line-p) ; already has one: edit it
               (skip-chars-forward " \t")
               (forward-char 1))
              (t                           ; else a new line just for the date
               (unless (bolp) (insert "\n"))
               (insert "\n")
               (backward-char 1)))
        (apply orig args))
    (apply orig args)))
(advice-add 'org-timestamp :around #'my/ztd--timestamp-under-heading)

;;;; Processing without holding Ctrl (Org's built-in speed commands)

;; With the cursor at the very start of a heading (on its first *), single keys act
;; on that heading: t state, w refile, k cut (trash), n/p next/previous heading,
;; ? lists them all. Anywhere else, keys type text as usual.
;; Note: this changes what those letters do at that one spot (they no longer type).
(setq org-use-speed-commands t)
;; On a heading line, the first C-e stops at the end of the heading's text, BEFORE
;; its tags (so you can edit the words without touching tags); a second C-e goes to
;; the true end of the line. C-a is left as it was (car = nil): Org's option would
;; also make the first C-a jump past the stars and TODO keyword, which is exactly
;; where speed keys don't work. Same commands, Org's own option, not a rebinding.
(setq org-special-ctrl-a/e '(nil . t))

;;;; Routines (written commitment, not a checklist)

(defvar my/ztd-routines (my/ztd-file "routines.org"))

;; Your day ends at 4am, not midnight: late-night work still counts as "today"
;; (Org's standard setting; also used by the agenda's idea of today).
(setq org-extend-today-until 4)

(defun my/ztd-routines (&rest _)
  "Open routines.org, the written definition of your daily routines."
  (interactive)
  (find-file my/ztd-routines))

(defun my/ztd-captures-open (&rest _)
  "Open captures.org at its first item, on the * (where speed keys like w work)."
  (interactive)
  (find-file my/ztd-captures)
  (widen)
  (goto-char (point-min))
  (if (re-search-forward org-heading-regexp nil t)
      (beginning-of-line)
    (message "Captures is empty")))

(defun my/ztd-guide (&rest _)
  "Open system_manual.org, the one-page description of my system."
  (interactive)
  (find-file (my/ztd-file "system_manual.org")))

;;;; Reminders for timed calendar items (macOS notification; Emacs must be open)

;; There's no daily routine reminder: the end-of-work-day routine has no fixed time.

(defun my/ztd-notify (title body)
  "Show TITLE and BODY as a macOS notification (from Emacs) and in the echo area."
  (message "%s: %s" title body)
  ;; AppleScript run inside Emacs, so macOS shows the notification as coming from Emacs
  (when (fboundp 'ns-do-applescript)
    (ignore-errors
      (ns-do-applescript
       (format "display notification %S with title %S sound name \"default\"" body title)))))

;; Anything with a time on the calendar (appointments) gets Org's standard
;; reminder: appt, fed from the agenda files.
(require 'appt)

;; Remind 10 minutes before, and again when it starts
(setq appt-message-warning-time 10
      appt-display-interval 10)

;; Show appt reminders as macOS notifications instead of a pop-up Emacs window
(setq appt-display-format 'window
      appt-disp-window-function
      (lambda (mins _now msg)
        ;; Several reminders at once arrive as lists; show each
        (cl-mapc (lambda (m text)
                   (my/ztd-notify (if (equal m "0") "Now" (format "In %s min" m)) text))
                 (ensure-list mins) (ensure-list msg)))
      appt-delete-window-function #'ignore)

(defun my/ztd-refresh-appt ()
  "Reload today's timed calendar entries into appt (replacing the old list)."
  (interactive)
  (let ((inhibit-message t))
    (org-agenda-to-appt t)))

(defvar my/ztd--midnight-timer nil "Timer that reloads appt reminders each night.")

;; Load them now, every night just after midnight, and whenever a view is rebuilt
;; (so a time you just added is picked up). appt-activate starts the checker.
(appt-activate 1)
(my/ztd-refresh-appt)
(when (timerp my/ztd--midnight-timer) (cancel-timer my/ztd--midnight-timer))
(setq my/ztd--midnight-timer
      (run-at-time "00:01" (* 24 60 60) #'my/ztd-refresh-appt))
(add-hook 'org-agenda-finalize-hook #'my/ztd-refresh-appt)

;;;; Views (C-c o = Org's agenda menu; a letter picks a view)

;; MITs (ZTD "plan" habit) are Org priorities, set with C-c , (or , in a view):
;;   A = today's 1-3 MITs     B = this week's MITs     SPC = clear
;; Both are picked at the end of the work day (today's for tomorrow).

;; A task with no priority set counts as C (Org's default would be B, which would
;; put every task in "This week's MITs"). So B and A mean only what I marked.
(setq org-priority-lowest ?C
      org-priority-default ?C)

;; Old items in tasks.org still carry the "project"/"agenda" tags from the
;; old system's headings; they're only noise in views, so don't print them there.
(setq org-agenda-hide-tags-regexp "\\`\\(project\\|agenda\\)\\'")

;; A SCHEDULED date on a task means "show it from this day": the task lists hide
;; it until then, and it stays until it's done. The second line is needed because
;; the MIT lists are tag-based (tags-todo), and Org skips the first setting in
;; tag-based views unless told otherwise.
(setq org-agenda-todo-ignore-scheduled 'future
      org-agenda-tags-todo-honor-ignore-options t)

(setq org-agenda-custom-commands
      '(("h" "Home: MITs + today"
         ;; "/TODO" = only TODO items: a QUEUED step never shows, even if marked
        ((tags-todo "+PRIORITY=\"A\"/TODO"
                     ((org-agenda-overriding-header "Today's MITs")))
          (tags-todo "+PRIORITY=\"B\"/TODO"
                     ((org-agenda-overriding-header "This week's MITs")))
          (agenda "" ((org-agenda-span 'day)
                      (org-agenda-overriding-header "Today")))))
        ;; What I can do now: every TODO in tasks.org and the active projects (QUEUED
        ;; steps left out). When the MITs are done, pick the next most important task
        ;; from here (ZTD). MITs sort to the top (priority first).
        ;; Replaces Org's built-in "t" (all unfinished items) at my request; that
        ;; list now lives on "l" below.
        ("t" "Tasks to do" todo "TODO"
         ((org-agenda-files (cons my/ztd-tasks (my/ztd-project-files)))
          (org-agenda-overriding-header "Tasks to do")
          (org-agenda-sorting-strategy '(priority-down))))
        ;; Master list: everything unfinished, TODO and QUEUED (what Org's "t"
        ;; showed). TODO before QUEUED, then by priority.
        ("l" "Master list (TODO + QUEUED)" todo ""
         ((org-agenda-files (cons my/ztd-tasks (my/ztd-project-files)))
          (org-agenda-overriding-header "Master list (TODO + QUEUED)")
          (org-agenda-sorting-strategy '(todo-state-up priority-down))))
        ;; Not a view: opens captures.org itself, ready to process (ZTD "process":
        ;; top to bottom until it's empty)
        ("c" "Captures (process top to bottom)" my/ztd-captures-open)
        ;; Not a view: opens routines.org
        ("r" "Routines" my/ztd-routines)
        ;; Not a view: opens system_manual.org, the one page describing this system
        ("g" "Guide to my system" my/ztd-guide)))
;; The week calendar is Org's built-in "a" view (starts Monday, like your week)

;; C-c + letter = user keys; Org's suggested C-c a is taken by Claude, so C-c o
(keymap-global-set "C-c o" #'org-agenda)

;; Open the home screen when Emacs starts
(defun my/ztd-home ()
  "Show the home view and return its buffer."
  (interactive)
  ;; Use the whole window: Org's default (reorganize-frame) would split the frame
  ;; and leave *scratch* showing in the other half at startup. C-c o is unchanged.
  (let ((org-agenda-window-setup 'current-window))
    (org-agenda nil "h"))
  (current-buffer))
(setq initial-buffer-choice #'my/ztd-home)

(provide 'my-ztd)
;;; my-ztd.el ends here
