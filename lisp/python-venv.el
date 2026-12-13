;;; python-venv.el --- Python always runs in the project's uv .venv, never on the system  -*- lexical-binding: t -*-

;; Rule: every Python buffer uses the nearest .venv folder above it.
;; - Found: the REPL, M-x compile, the debugger and the language server all use it.
;; - Not found: you get a message, and Python refuses to run until you `uv sync`.

(defvar-local my/python-venv nil
  "This buffer's .venv folder, or nil if its project has none.")

(defun my/python--venv-at (dir)
  "The nearest .venv folder at or above DIR, stale or not, or nil."
  (let ((root (locate-dominating-file (or dir default-directory) ".venv")))
    (when root
      (let ((venv (expand-file-name ".venv" root)))
        (when (file-directory-p venv)
          (file-name-as-directory venv))))))

(defun my/python--venv-stale-p (venv)
  "Non-nil if VENV was built in a different folder (the project was moved).
Its launchers (bin/marimo, bin/pytest, ...) then point at the old path and fail."
  (let ((activate (expand-file-name "bin/activate" venv)))
    (when (file-exists-p activate)
      (with-temp-buffer
        (insert-file-contents activate)
        (when (re-search-forward "^VIRTUAL_ENV=['\"]?\\([^'\"\n]+\\)" nil t)
          (not (equal (file-truename (directory-file-name (match-string 1)))
                      (file-truename (directory-file-name venv)))))))))

(defun my/python-find-venv (&optional dir)
  "The usable .venv for DIR (default: current folder), or nil if missing or stale."
  (let ((venv (my/python--venv-at dir)))
    (and venv (not (my/python--venv-stale-p venv)) venv)))

(defun my/python-venv-problem (&optional dir)
  "Why Python can't run in DIR, with how to fix it. Nil if it can."
  (let ((venv (my/python--venv-at dir)))
    (cond ((null venv)
           "No .venv here. Run `uv sync` (or `uv init`) first; Python never runs on the system")
          ((my/python--venv-stale-p venv)
           (format "This project's .venv was built in another folder (the project was moved). Re-sync it:  cd %s && rm -rf .venv && uv sync"
                   (shell-quote-argument
                    (abbreviate-file-name (file-name-directory (directory-file-name venv)))))))))

(defun my/python-use-venv ()
  "Point this buffer's Python tools at its .venv, or warn if there is none."
  (setq my/python-venv (my/python-find-venv))
  (if my/python-venv
      (let ((bin (expand-file-name "bin" my/python-venv)))
        ;; Programs Emacs starts from this buffer find the venv's tools first
        (setq-local exec-path (cons bin exec-path))
        ;; Same for the shell environment they inherit (like `source .venv/bin/activate')
        (setq-local process-environment
                    (append (list (concat "VIRTUAL_ENV=" (directory-file-name my/python-venv))
                                  (concat "PATH=" bin path-separator (getenv "PATH")))
                            process-environment))
        ;; The REPL (M-x run-python) uses the venv's Python
        (setq-local python-shell-interpreter (expand-file-name "python" bin))
        (setq-local python-shell-virtualenv-root my/python-venv))
    (message "%s" (my/python-venv-problem))))

;; Run before Eglot starts (depth -10), so the language server (ty) sees the venv too
(add-hook 'python-base-mode-hook #'my/python-use-venv -10)

;; Never fall back to system Python
(defun my/python-run-python-in-venv (orig &rest args)
  "Run the REPL with the current folder's .venv, or refuse if there is none."
  (let ((venv (my/python-find-venv)))                 ; checked fresh each time
    (unless venv
      (user-error "%s" (my/python-venv-problem)))
    (let ((python-shell-interpreter (expand-file-name "bin/python" venv))
          (python-shell-virtualenv-root venv))
      (apply orig args))))
(advice-add 'run-python :around #'my/python-run-python-in-venv)

(defun my/python-compile-needs-venv (&rest _)
  "In a Python buffer, refuse M-x compile when there is no .venv."
  (when (and (derived-mode-p 'python-base-mode) (not (my/python-find-venv)))
    (user-error "%s" (my/python-venv-problem))))
(advice-add 'compile :before #'my/python-compile-needs-venv)

(provide 'python-venv)
;;; python-venv.el ends here
