;;; marimo.el --- Open marimo notebooks in marimo's browser editor, from Emacs  -*- lexical-binding: t -*-

;; C-c m e      open this notebook in marimo's editor (marimo edit)
;; C-c m r      open it as a read-only app instead (marimo run)
;; M-x my/marimo-stop   stop this notebook's marimo server
;;
;; marimo runs from the project's .venv (never system Python), so the project
;; needs it installed: uv add marimo. Each notebook gets one server; pressing
;; C-c m e again just reopens the browser tab. Server output is in *marimo: FILE*.

(require 'python-venv)
(require 'ansi-color)

(defvar my/marimo-servers (make-hash-table :test #'equal)
  "Running marimo servers: file path -> process.")

(defun my/marimo-notebook-p ()
  "Non-nil if the current buffer is a marimo notebook."
  (save-excursion
    (goto-char (point-min))
    (and (re-search-forward "^import marimo" nil t)
         (re-search-forward "^app = marimo\\.App(" nil t))))

(defun my/marimo--url (proc)
  "The URL marimo printed for PROC, or nil if it hasn't printed one yet."
  (let ((buf (process-buffer proc)))
    (when (buffer-live-p buf)
      (with-current-buffer buf
        ;; marimo colors its output; strip the color codes before reading the URL
        (let ((text (ansi-color-filter-apply (buffer-string))))
          (when (string-match "https?://[^ \t\n]+" text)
            (match-string 0 text)))))))

(defun my/marimo--open-when-ready (proc tries)
  "Open PROC's URL in the browser once marimo prints it (give up after TRIES)."
  (let ((url (my/marimo--url proc)))
    (cond (url (browse-url url))
          ((and (> tries 0) (process-live-p proc))
           (run-at-time 0.5 nil #'my/marimo--open-when-ready proc (1- tries)))
          (t (message "marimo didn't start; see buffer %s" (buffer-name (process-buffer proc)))))))

(defun my/marimo (&optional run-mode)
  "Open this marimo notebook in the browser. RUN-MODE non-nil: read-only (marimo run)."
  (interactive "P")
  (unless (and buffer-file-name (derived-mode-p 'python-base-mode) (my/marimo-notebook-p))
    (user-error "This buffer isn't a marimo notebook"))
  (let* ((file buffer-file-name)
         (proc (gethash file my/marimo-servers)))
    (if (process-live-p proc)
        (my/marimo--open-when-ready proc 20)          ; already running: reopen the tab
      (let* ((venv (or (my/python-find-venv)            ; checked fresh each time
                       (user-error "%s" (my/python-venv-problem))))
             (marimo (expand-file-name "bin/marimo" venv)))
        (unless (file-executable-p marimo)
          (user-error "marimo isn't installed in this project's .venv. Run `uv add marimo`"))
        (save-buffer)
        ;; Clear old output so we don't reopen a dead server's URL
        (with-current-buffer (get-buffer-create (concat "*marimo: " (file-name-nondirectory file) "*"))
          (erase-buffer))
        (setq proc (make-process
                    :name (concat "marimo: " (file-name-nondirectory file))
                    :buffer (get-buffer-create (concat "*marimo: " (file-name-nondirectory file) "*"))
                    ;; --watch: reload the notebook when the file changes on disk (e.g. edits
                    ;; made outside the browser), so the editor never saves over them.
                    ;; --headless: don't let marimo open a browser tab; Emacs opens it instead.
                    :command (list marimo (if run-mode "run" "edit") "--watch" "--headless" file)
                    :noquery t))                       ; quitting Emacs stops it without asking
        (puthash file proc my/marimo-servers)
        (message "Starting marimo %s..." (if run-mode "run" "edit"))
        (my/marimo--open-when-ready proc 40)))))

(defun my/marimo-stop ()
  "Stop the marimo server for this notebook."
  (interactive)
  (let ((proc (gethash buffer-file-name my/marimo-servers)))
    (if (process-live-p proc)
        (progn (delete-process proc) (message "marimo stopped"))
      (message "No marimo server running for this file"))
    (remhash buffer-file-name my/marimo-servers)))

(defun my/marimo-edit ()
  "Open this marimo notebook in marimo's editor."
  (interactive)
  (my/marimo nil))

(defun my/marimo-run ()
  "Open this marimo notebook as a read-only app."
  (interactive)
  (my/marimo t))

(keymap-global-set "C-c m e" #'my/marimo-edit)
(keymap-global-set "C-c m r" #'my/marimo-run)

(provide 'marimo)
;;; marimo.el ends here
