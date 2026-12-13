;;; web-search.el --- Quick web searches inside Emacs (eww + your omnisearch)  -*- lexical-binding: t -*-

;; C-c s   Search the web: type a query, results open in eww (Emacs's built-in,
;;         text-only browser) using your own omnisearch at localhost:8087.
;;         q closes eww and puts you back exactly where you were.
;;         Cmd-[ / Cmd-] go back / forward, like in Helium.
;; &       (in eww) open this page in a new Helium window instead. When you close
;;         that window, Emacs comes back to the front by itself.

(require 'eww)

(defvar my/search-url "http://localhost:8087/search?q="
  "Your omnisearch instance (code/omnisearch, config.ini: port 8087).")

(defun my/web-search (query)
  "Search the web for QUERY in eww."
  (interactive (list (read-string "Search the web: " nil nil (thing-at-point 'symbol t))))
  (eww (concat my/search-url (url-hexify-string query))))

(defconst my/helium-script
  "on run argv
  set u to item 1 of argv
  tell application \"Helium\"
    set w to make new window
    set URL of active tab of w to u
    set wid to id of w
    activate
  end tell
  repeat
    delay 0.5
    tell application \"Helium\"
      if not (exists window id wid) then exit repeat
    end tell
  end repeat
  tell application \"Emacs\" to activate
end run"
  "Open a URL in a new Helium window; when that window closes, bring Emacs back.")

(defun my/browse-in-helium-window (url &rest _)
  "Open URL in a new Helium window and return to Emacs when it's closed.
If Helium can't be scripted, still open the window (without the auto-return)."
  (make-process
   :name "helium-window" :noquery t
   :command (list "osascript" "-e" my/helium-script url)
   :sentinel (lambda (proc _)
               (when (and (memq (process-status proc) '(exit signal))
                          (not (zerop (process-exit-status proc))))
                 ;; fallback: plain new window
                 (start-process "helium-open" nil "open" "-na" "Helium" "--args" "--new-window" url)))))

;; eww's built-in & key ("open in external browser") uses this. Emacs 31 only
;; uses it if it's labeled as an external browser, hence the property.
(function-put 'my/browse-in-helium-window 'browse-url-browser-kind 'external)
(setq browse-url-secondary-browser-function #'my/browse-in-helium-window)

(keymap-global-set "C-c s" #'my/web-search)

;; Back / forward like in Helium: Cmd-[ and Cmd-] (left Cmd = super in Emacs)
(keymap-set eww-mode-map "s-[" #'eww-back-url)
(keymap-set eww-mode-map "s-]" #'eww-forward-url)

(provide 'web-search)
;;; web-search.el ends here
