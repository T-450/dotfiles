;; helix.scm: custom QOL commands, Microscope pickers, and re-exported Steel plugin commands.
;; Linked into ~/.config/helix/helix.scm by `install.sh --link`; every `(provide ...)` symbol is
;; exposed as a Helix `:command` for `config.toml` bindings and command mode.

(require-builtin helix/components)
(require-builtin helix/core/text as text.)

(require "helix/commands.scm")
(require "helix/editor.scm")
(require "helix/misc.scm")
(require "helix/static.scm")

(require "splash-hx/splash.scm")
(require "smooth-scroll/smooth-scroll.scm")
(require "who/who.scm")
(require "xit/xit.scm")
(require "grove/grove.scm")
(require "microscope/microscope.scm")
(require "microscope/previewer.scm")
(require "microscope/microscope-file-explorer.scm")

(provide smart-line-start
         extend-smart-line-start
         move-lines-down
         move-lines-up
         duplicate-line-below
         duplicate-line-above
         yank-path
         yank-abs-path
         yank-file-line
         trim-trailing-whitespace
         open-in-browser
         microscope-todos
         microscope-git-files
         microscope-file-explorer
         ;; Re-exported plugin commands so config.toml / `:` always resolve them
         show-splash
         half-page-up-smooth
         half-page-down-smooth
         page-up-smooth
         page-down-smooth
         who-toggle
         Git
         git
         git-diff
         git-diff-selection
         git-branches
         git-branch-graph
         grove-focus!
         grove-visibility-toggle!)

;; --- helpers ---

(define (run-capture prog args)
  (let ([proc (~> (command prog args)
                  with-stdout-piped
                  with-stderr-piped
                  spawn-process)])
    (if (Ok? proc)
        (let* ([child (Ok->value proc)]
               [out (read-port-to-string (child-stdout child))])
          (wait child)
          out)
        "")))

(define (split-nonempty s)
  (filter (lambda (l) (> (string-length l) 0))
          (split-many s "\n")))

(define (clipboard-copy! text)
  (let ([proc (~> (command "wl-copy" '())
                  with-stdin-piped
                  spawn-process)])
    (when (Ok? proc)
      (let* ([child (Ok->value proc)]
             [in (child-stdin child)])
        (display text in)
        (close-output-port in)
        (wait child)))))

(define (current-relative-path)
  (let ([path (cx->current-file)])
    (if (or (not path) (string=? path ""))
        #f
        (let* ([cwd (trim (run-capture "pwd" '()))]
               [prefix (string-append cwd "/")])
          (if (starts-with? path prefix)
              (substring path (string-length prefix))
              path)))))

(define (current-line-count)
  (let* ([doc-id (editor->doc-id (editor-focus))]
         [rope (editor->text doc-id)])
    (text.rope-len-lines rope)))

;; --- navigation & editing QOL ---

;;@doc
;; Jump to the first non-whitespace character on the line; if already there, jump to column 0.
(define (smart-line-start)
  (let ([before (cursor-position)])
    (goto_first_nonwhitespace)
    (when (= before (cursor-position))
      (goto_line_start))))

;;@doc
;; Extend selection to the first non-whitespace character; if already there, extend to column 0.
(define (extend-smart-line-start)
  (let ([before (cursor-position)])
    (extend_to_first_nonwhitespace)
    (when (= before (cursor-position))
      (extend_to_line_start))))

;;@doc
;; Move the current line (or selected lines) down by one line.
(define (move-lines-down)
  (let ([total (current-line-count)])
    (extend_to_line_bounds)
    (when (< (+ (get-current-line-number) 1) total)
      (delete_selection)
      (paste_after))))

;;@doc
;; Move the current line (or selected lines) up by one line.
(define (move-lines-up)
  (extend_to_line_bounds)
  (let ([before (get-current-line-number)])
    (when (> before 0)
      (delete_selection)
      ;; Deleting the final line already pulls the cursor onto the preceding line.
      (when (= (get-current-line-number) before)
        (move_line_up))
      (paste_before))))

;;@doc
;; Duplicate the current line (or selected lines) immediately below.
(define (duplicate-line-below)
  (extend_to_line_bounds)
  (yank)
  (paste_after))

;;@doc
;; Duplicate the current line (or selected lines) immediately above.
(define (duplicate-line-above)
  (extend_to_line_bounds)
  (yank)
  (paste_before))

;;@doc
;; Strip trailing spaces and tabs from every line in the current buffer.
(define (trim-trailing-whitespace)
  (let ([line (+ 1 (get-current-line-number))])
    (select_all)
    (pipe "sed 's/[[:blank:]]\\+$//'")
    (collapse_selection)
    (goto (int->string line))
    (set-status! "Trimmed trailing whitespace")))

;; --- clipboard & repository helpers ---

;;@doc
;; Copy the current file's path relative to the working directory to the system clipboard.
(define (yank-path)
  (let ([rel (current-relative-path)])
    (if rel
        (begin
          (clipboard-copy! rel)
          (set-status! (string-append "Yanked " rel)))
        (set-warning! "Buffer has no file path"))))

;;@doc
;; Copy the current file's absolute path to the system clipboard.
(define (yank-abs-path)
  (let ([path (cx->current-file)])
    (if (and path (> (string-length path) 0))
        (begin
          (clipboard-copy! path)
          (set-status! (string-append "Yanked " path)))
        (set-warning! "Buffer has no file path"))))

;;@doc
;; Copy `relative/path:line` (1-indexed) for the cursor position to the system clipboard.
(define (yank-file-line)
  (let ([rel (current-relative-path)])
    (if rel
        (let ([ref (string-append rel ":" (int->string (+ 1 (get-current-line-number))))])
          (clipboard-copy! ref)
          (set-status! (string-append "Yanked " ref)))
        (set-warning! "Buffer has no file path"))))

;;@doc
;; Open the current file and line on GitHub via `gh browse`.
(define (open-in-browser)
  (let ([rel (current-relative-path)])
    (if rel
        (let* ([target (string-append rel ":" (int->string (+ 1 (get-current-line-number))))]
               [proc (~> (command "gh" (list "browse" target))
                         with-stdout-piped
                         with-stderr-piped
                         spawn-process)])
          (if (Ok? proc)
              (set-status! (string-append "Opened " target))
              (set-warning! "gh browse failed")))
        (set-warning! "Buffer has no file path"))))

;; --- Microscope custom pickers ---

(define (string-contains-ci? hay needle)
  (string-contains? (string->lower hay) (string->lower needle)))

;;@doc
;; Telescope-style picker over TODO/FIXME/HACK/NOTE annotations in the workspace via ripgrep.
(define (microscope-todos)
  (define (fetch query state)
    (let* ([items (or state
                      (split-nonempty
                        (run-capture "rg"
                                     '("--no-heading" "--line-number" "--color=never"
                                       "\\b(TODO|FIXME|HACK|NOTE)\\b"))))]
           [filtered (if (string=? query "")
                         items
                         (filter (lambda (line) (string-contains-ci? line query)) items))])
      filtered))

  (define (show item width)
    (let ([parts (split-many item ":")])
      (if (>= (length parts) 3)
          (let ([file (car parts)]
                [line (cadr parts)]
                [text (trim (string-join (cddr parts) ":"))])
            (Line (list (cons (string-append file ":" line " ") "ui.text.directory")
                        (cons text "ui.text"))
                  '()))
          (Line (list (cons item "ui.text")) '()))))

  (define (on-select item state)
    (let ([parts (split-many item ":")])
      (when (>= (length parts) 2)
        (open (car parts))
        (goto (cadr parts))))
    (cons event-result/close state))

  (define (preview item)
    (let ([parts (split-many item ":")])
      (if (>= (length parts) 1)
          (file-previewer (car parts))
          '())))

  (microscope (Picker fetch show on-select preview)))

;;@doc
;; Telescope-style picker over git-tracked files with live preview.
(define (microscope-git-files)
  (define (fetch query state)
    (let ([files (or state (split-nonempty (run-capture "git" '("ls-files"))))])
      (if (string=? query "")
          files
          (filter (lambda (f) (string-contains-ci? f query)) files))))

  (define (show path width)
    (Line (list (cons path "ui.text")) '()))

  (define (on-select path state)
    (open path)
    (cons event-result/close state))

  (microscope (Picker fetch show on-select file-previewer)))
