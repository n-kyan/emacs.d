;;; new-project.el --- M-x my/new-<extension>-project: new projects in one step  -*- lexical-binding: t -*-

;; M-x my/new-py-project    uv project (+ default dev packages)
;; M-x my/new-cpp-project   CMake project, configured so clangd works immediately
;; M-x my/new-jl-project    Julia project environment (Project.toml)
;;
;; Every one of them:
;; 1. Asks for the folder, then confirms with y/n (n cancels, nothing is created).
;; 2. Refuses if the folder exists and isn't empty.
;; 3. Sets up the language's project files.
;; 4. Writes README.md ("project init"), notes.org and a starter CLAUDE.md.
;; 5. Makes a LOCAL git repo and commits everything as "project init". Never GitHub.
;; 6. Opens the folder in Dired.

;;;; Shared steps

(defun my/new-project--run (dir program &rest args)
  "Run PROGRAM with ARGS in DIR. On failure, show the output and stop."
  (let ((default-directory dir)
        (out (get-buffer-create "*new-project*")))
    (unless (executable-find program)
      (user-error "`%s' isn't installed (or isn't on Emacs's PATH)" program))
    (with-current-buffer out
      (goto-char (point-max))
      (insert (format "\n$ %s %s\n" program (mapconcat #'identity args " "))))
    (unless (eql 0 (apply #'call-process program nil out nil args))
      (display-buffer out)
      (user-error "`%s %s' failed; see *new-project*" program (car args)))))

(defun my/new-project--write (dir file &rest text)
  "Write TEXT (strings, concatenated) to FILE inside DIR, creating folders."
  (let ((path (expand-file-name file dir)))
    (make-directory (file-name-directory path) t)
    (with-temp-file path (apply #'insert text))))

(defun my/new-project--name (dir)
  "The project's name: DIR's folder name."
  (file-name-nondirectory (directory-file-name dir)))

(defun my/new-project--start (prompt)
  "Ask for the folder with PROMPT, confirm, check it's free. Return the folder."
  (let ((dir (file-name-as-directory (expand-file-name (read-directory-name prompt)))))
    (unless (y-or-n-p (format "Create project at %s? " (abbreviate-file-name dir)))
      (user-error "Cancelled"))
    (when (and (file-exists-p dir) (directory-files dir nil "\\`[^.]\\|\\`\\.[^.]"))
      (user-error "%s already exists and isn't empty" (abbreviate-file-name dir)))
    (with-current-buffer (get-buffer-create "*new-project*") (erase-buffer))
    (make-directory dir t)
    (message "Setting up %s..." (abbreviate-file-name dir))
    dir))

(defun my/new-project--finish (dir claude-notes)
  "README, CLAUDE.md (with CLAUDE-NOTES), local git commit, then open DIR."
  (my/new-project--write dir "README.md" "project init\n")
  ;; Project notes, kept next to the code
  (my/new-project--write dir "notes.org" "#+title: " (my/new-project--name dir) " notes\n\n")
  (my/new-project--write dir "CLAUDE.md" "# " (my/new-project--name dir) "\n\n" claude-notes)
  (unless (file-directory-p (expand-file-name ".git" dir))
    (my/new-project--run dir "git" "init"))
  (my/new-project--run dir "git" "add" "-A")
  (my/new-project--run dir "git" "commit" "-m" "project init")
  (dired dir)
  (message "Project ready: %s" (abbreviate-file-name dir)))

;;;; Python

(defvar my/new-py-project-dev-packages '("debugpy")
  "Dev packages every new Python project gets (`uv add --dev ...').")

(defun my/new-py-project ()
  "Create a new uv Python project."
  (interactive)
  (let ((dir (my/new-project--start "New Python project folder: ")))
    ;; pyproject.toml, main.py, .python-version, git repo, Python .gitignore
    (my/new-project--run dir "uv" "init")
    ;; Default dev packages; also creates .venv and uv.lock
    (when my/new-py-project-dev-packages
      (apply #'my/new-project--run dir "uv" "add" "--dev" my/new-py-project-dev-packages))
    ;; Move uv's main.py into src/ (standard layout); it already has the
    ;; def main() / if __name__ == "__main__": boilerplate
    (make-directory (expand-file-name "src" dir) t)
    (rename-file (expand-file-name "main.py" dir) (expand-file-name "src/main.py" dir))
    (my/new-project--finish
     dir "Python project managed with uv. Entry point: src/main.py. Run code with `uv run`, add packages with `uv add`.\n")))

;;;; C++

(defun my/new-cpp-project ()
  "Create a new CMake C++ project, configured so clangd works immediately."
  (interactive)
  (let* ((dir (my/new-project--start "New C++ project folder: "))
         ;; CMake target names can't contain spaces etc.
         (target (replace-regexp-in-string "[^A-Za-z0-9_-]" "_" (my/new-project--name dir))))
    (my/new-project--write
     dir "CMakeLists.txt"
     "cmake_minimum_required(VERSION 3.20)\n"
     "project(" target " LANGUAGES CXX)\n\n"
     "set(CMAKE_CXX_STANDARD 20)\n"
     "set(CMAKE_CXX_STANDARD_REQUIRED ON)\n"
     "# Writes build/compile_commands.json, which clangd reads to understand the project\n"
     "set(CMAKE_EXPORT_COMPILE_COMMANDS ON)\n\n"
     ;; Glob every .cpp under src/ so new files build and link without editing
     ;; this file; CONFIGURE_DEPENDS re-checks the list on every build.
     "# Every .cpp under src/ (CONFIGURE_DEPENDS: new files are picked up on the next build)\n"
     "file(GLOB_RECURSE SOURCES CONFIGURE_DEPENDS src/*.cpp)\n"
     "add_executable(" target " ${SOURCES})\n")
    (my/new-project--write
     dir "src/main.cpp"
     "#include <iostream>\n\nint main() {\n    std::cout << \"Hello\\n\";\n    return 0;\n}\n")
    ;; build/ is generated; .cache/ is clangd's index
    (my/new-project--write dir ".gitignore" "build/\n.cache/\n")
    ;; C-x p c / M-x compile default to building the project
    (my/new-project--write dir ".dir-locals.el"
                           "((nil . ((compile-command . \"cmake --build build\"))))\n")
    ;; Configure once (Debug build, so dape/lldb can debug it)
    (my/new-project--run dir "cmake" "-S" "." "-B" "build" "-DCMAKE_BUILD_TYPE=Debug")
    (my/new-project--finish
     dir (concat "C++20 project built with CMake.\n"
                 "Build: `cmake --build build`. Binary: `build/" target "`.\n"))))

;;;; Julia

(defun my/new-jl-project ()
  "Create a new Julia project environment."
  (interactive)
  (let ((dir (my/new-project--start "New Julia project folder: ")))
    ;; An empty Project.toml makes the folder its own environment; packages
    ;; added with `] add' while the project is active are recorded here.
    (my/new-project--write dir "Project.toml" "")
    ;; @main (Julia 1.11+): Julia calls this when the file is run as a script
    (my/new-project--write dir "src/main.jl"
                           "function (@main)(args)\n    println(\"Hello\")\n    return 0\nend\n")
    (my/new-project--finish
     dir (concat "Julia project environment (Project.toml). Always run with `julia --project`;\n"
                 "add packages from that REPL with `] add Name`.\n"))))

(provide 'new-project)
;;; new-project.el ends here
