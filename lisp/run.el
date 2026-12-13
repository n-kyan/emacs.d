;;; run.el --- One run command for every language  -*- lexical-binding: t -*-

;; C-c r   asks which file to run. The project's main file(s) (main.py / main.cpp /
;;         main.jl, in src/ or the root) are listed first, so RET runs main.
;;         Type to search all runnable files in the project instead.
;;
;; How each language runs (always from the project root, inside the project's
;; own environment, in a Ghostel terminal you can type into):
;;   .py   uv run python FILE                  (needs pyproject.toml)
;;   .jl   julia --project FILE                (needs Project.toml)
;;   .cpp  main.cpp with CMakeLists.txt: cmake --build build, then run the binary
;;         any other .cpp: compile just that file with c++ into build/single/, run it
;; When it finishes the buffer becomes a normal read-only buffer where errors
;; are clickable and `g' reruns.

(require 'project)
(require 'python-venv)
(require 'ghostel-compile)   ; runs commands in a Ghostel terminal

(defvar my/run-main-files
  '("main.py" "src/main.py" "main.cpp" "src/main.cpp" "main.jl" "src/main.jl")
  "Where to look for a project's main file, relative to the project root.")

(defun my/run--root ()
  "The current project's root folder, or an error."
  (let ((proj (project-current)))
    (unless proj (user-error "Not inside a project (no git repo found)"))
    (file-name-as-directory (expand-file-name (project-root proj)))))

(defun my/run--require (root file what)
  "Error unless FILE exists in ROOT; WHAT explains how to fix it."
  (unless (file-exists-p (expand-file-name file root))
    (user-error "No %s in %s. %s" file (abbreviate-file-name root) what)))

(defun my/run--cmake-target (root)
  "The first add_executable target in ROOT's CMakeLists.txt."
  (with-temp-buffer
    (insert-file-contents (expand-file-name "CMakeLists.txt" root))
    (if (re-search-forward "add_executable(\\s-*\\([^ \t\n)]+\\)" nil t)
        (match-string 1)
      (user-error "No add_executable(...) in CMakeLists.txt"))))

(defun my/run--command (root file)
  "Shell command that runs FILE (absolute) from ROOT."
  (let ((rel (shell-quote-argument (file-relative-name file root)))
        (ext (file-name-extension file))
        (main-p (equal (file-name-nondirectory file) (concat "main." (file-name-extension file)))))
    (pcase ext
      ("py"
       (my/run--require root "pyproject.toml" "Make it a uv project first (uv init).")
       (when (and (file-directory-p (expand-file-name ".venv" root))
                  (not (my/python-find-venv root)))
         (user-error "%s" (my/python-venv-problem root)))
       (format "uv run python %s" rel))
      ("jl"
       (my/run--require root "Project.toml" "Make it a Julia project first.")
       (format "julia --project %s" rel))
      ("cpp"
       (if (and main-p (file-exists-p (expand-file-name "CMakeLists.txt" root)))
           (let ((bin (shell-quote-argument (concat "build/" (my/run--cmake-target root)))))
             (concat
              ;; configure once if build/ doesn't exist yet
              (unless (file-directory-p (expand-file-name "build" root))
                "cmake -S . -B build -DCMAKE_BUILD_TYPE=Debug && ")
              "cmake --build build && " bin))
         (let ((bin (shell-quote-argument
                     (concat "build/single/" (file-name-base file)))))
           (format "mkdir -p build/single && c++ -std=c++20 -g %s -o %s && %s" rel bin bin))))
      (_ (user-error "Don't know how to run .%s files" ext)))))

(defun my/run--choose (root)
  "Ask which file to run: main file(s) first, then every runnable project file."
  (let* ((mains (seq-filter (lambda (f) (file-exists-p (expand-file-name f root)))
                            my/run-main-files))
         (others (sort (seq-remove
                        (lambda (f) (member f mains))
                        (mapcar (lambda (f) (file-relative-name f root))
                                (seq-filter (lambda (f) (member (file-name-extension f) '("py" "cpp" "jl")))
                                            (project-files (project-current)))))
                       #'string<))
         (candidates (append mains others))
         ;; Keep our order (mains on top) instead of the usual sorting
         (table (lambda (str pred action)
                  (if (eq action 'metadata)
                      '(metadata (category . project-file)
                                 (display-sort-function . identity)
                                 (cycle-sort-function . identity))
                    (complete-with-action action candidates str pred)))))
    (unless candidates (user-error "No .py, .cpp or .jl files in this project"))
    (expand-file-name
     (completing-read (if mains (format "Run (RET = %s): " (car mains)) "Run file: ")
                      table nil t nil nil (car mains))
     root)))

(defun my/run ()
  "Pick a file in this project (main file first) and run it in Ghostel."
  (interactive)
  (let* ((root (my/run--root))
         (file (my/run--choose root))
         (command (my/run--command root file)))
    (save-some-buffers t)                     ; run what you see, not what's on disk
    (let ((default-directory root)
          (ghostel-compile-buffer-name
           (format "*run: %s*" (file-name-nondirectory (directory-file-name root))))
          (compile-command compile-command))  ; keep M-x compile's default untouched
      (ghostel-compile command t))))          ; t = you can type into the program

(keymap-global-set "C-c r" #'my/run)

(provide 'run)
;;; run.el ends here
