;; init.scm: Steel startup script for Helix (`helix-steel`).
;; Linked into ~/.config/helix/init.scm by `install.sh --link`. Loads plugins installed into
;; ~/.local/share/steel/cogs by `helix/setup.sh`, starts docked/statusline components, and shows
;; the splash screen when Helix starts with no file arguments.

(require "helix.scm")
(require "context/context.scm")
(require "grove/grove.scm")
(require "splash-hx/splash.scm")
(require "smooth-scroll/smooth-scroll.scm")
(require "who/who.scm")
(require "xit/xit.scm")
(require "microscope/microscope.scm")

;; Keep Grove docked when Helix is started for a workspace (`helix -w .`), otherwise show it on
;; demand via `space x` (`:grove-focus!`) and toggle pinning with `space X`.
(define (grove-workspace-launch?)
  (let loop ([args (cdr (command-line))])
    (cond
      [(null? args) #f]
      [(equal? (car args) "--") #f]
      [(or (equal? (car args) "-w")
           (equal? (car args) "--working-dir"))
       #t]
      [else (loop (cdr args))])))

(grove-start!
  #:icons #t
  #:guides #t
  #:side 'left
  #:width 32
  #:visibility (if (grove-workspace-launch?) 'always 'focused))

;; Tree-sitter breadcrumbs in the center of the statusline.
(context-enable 'center)

;; Show the splash screen when started bare (`helix` with no positional arguments or flags).
(when (= (length (command-line)) 1)
  (show-splash))
