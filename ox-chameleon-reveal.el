;;; ox-chameleon-reveal.el --- Reveal.js support for ox-chameleon -*- lexical-binding: t; -*-
;;
;; Copyright (C) 2021 TEC
;;
;; Author: TEC <https://github.com/tecosaur>
;; Maintainer: TEC <tec@tecosaur.com>
;; Created: August 15, 2021
;; Modified: August 15, 2021
;; Version: 0.0.1
;; Keywords: convenience faces
;; Homepage: https://github.com/tecosaur/ox-chameleon
;; Package-Requires: ((emacs "26.3") (ox-chameleon-core "0.0.1") (org-re-reveal "3.0"))
;;
;; This file is not part of GNU Emacs.
;;
;;; Commentary:
;;
;;  Reveal.js export support for ox-chameleon
;;
;;; Code:

(require 'ox-chameleon-core)
(require 'org-re-reveal)

(defvar ox-chameleon-reveal--active nil
  "Whether chameleon is active for current reveal.js export.")

(defun ox-chameleon-generate-reveal-colourings (info)
  "Generate CSS for reveal.js presentations."
  (let ((engrave-faces-current-preset-style (ox-chameleon--get-theme info)))
    (require 'engrave-faces-html)
    (concat "<style>"
            (ox-chameleon-reveal--generate-root-style)
            ".reveal-viewport { background: var(--bg); color: var(--fg); font-family: var(--variable-pitch-font);}"
            ".reveal.cube .slides section { padding: 50px; }"
            ".reveal .slides { text-align: left; }"
            "pre { font-family: var(--fixed-pitch-font);}"
            (ox-chameleon-reveal--generate-heading-style)
            (ox-chameleon-reveal--generate-code-style)
            (ox-chameleon-reveal--face-to-css 'link "a")
            (ox-chameleon-reveal--face-to-css 'link-visited "a:visited")
            (ox-chameleon-reveal--face-to-css 'highlight "a:hover")
            "</style>")))

(defun ox-chameleon-reveal--generate-root-style ()
  (concat
   ":root {"
   (apply #'format "--bg: #%s;\n--fg: #%s;\n" (ox-chameleon--generate-fgbg-colours))
   (ox-chameleon-reveal--generate-ansi-colours)
   (format "--variable-pitch-font: '%s';\n--fixed-pitch-font: '%s';"
           (ox-chameleon--face-attr 'variable-pitch :family)
           (ox-chameleon--face-attr 'default :family))
   "}"))

(defun ox-chameleon-reveal--generate-ansi-colours ()
  (string-join
   (cl-loop for colour in '(yellow red black green blue cyan white magenta)
            collect (format "--%s: %s; --bright-%s: %s;"
                            colour
                            (ox-chameleon--face-attr
                             (intern (format "ansi-color-%s" colour))
                             :foreground)
                            colour
                            (ox-chameleon--face-attr
                             (intern (format "ansi-color-bright-%s" colour))
                             :foreground)))))

(defun ox-chameleon-reveal--generate-heading-style ()
  (string-join
   (cl-loop for i from 1 to 5
            collect (ox-chameleon-reveal--face-to-css
                     (intern (format "outline-%s" i))
                     (format ".reveal h%s" i)))))

(defun ox-chameleon-reveal--generate-code-style ()
  (concat
   (ox-chameleon-reveal--face-to-css 'org-block ".org-src-container")
   (ox-chameleon-reveal--face-to-css 'highlight-quoted-symbol ".org-highlight-quoted-symbol")
   (ox-chameleon-reveal--face-to-css 'highlight-quoted-quote ".org-highlight-quoted-quote")
   (ox-chameleon-reveal--face-to-css 'highlight-numbers-number ".org-highlight-numbers-number")
   (ox-chameleon-reveal--generate-code-style-font-lock)
   (ox-chameleon-reveal--generate-rainbow-parens)
   (ox-chameleon-reveal--generate-block-names)))

(defun ox-chameleon-reveal--generate-code-style-font-lock ()
  (string-join
   (mapcar (lambda (face)
             (ox-chameleon-reveal--face-to-css
              face
              (format ".org-%s" (substring (symbol-name face) 10 -5))))
           '(font-lock-comment-face
             font-lock-comment-delimiter-face
             font-lock-string-face
             font-lock-doc-face
             font-lock-doc-markup-face
             font-lock-keyword-face
             font-lock-builtin-face
             font-lock-function-name-face
             font-lock-variable-name-face
             font-lock-type-face
             font-lock-constant-face
             font-lock-warning-face
             font-lock-negation-char-face
             font-lock-preprocessor-face))))

(defun ox-chameleon-reveal--generate-rainbow-parens ()
  (when (require 'rainbow-delimiters nil t)
    (string-join
     (cl-loop for i from 1 to 9
              collect (ox-chameleon-reveal--face-to-css
                       (intern (format "rainbow-delimiters-depth-%s-face" i))
                       (format ".org-rainbow-delimiters-depth-%s" i))))))

(defun ox-chameleon-reveal--src-lang-to-css (lang &optional name)
  (let ((lang-str (if (symbolp lang) (symbol-name lang) lang))
        (name-str (when name (if (symbolp name) (symbol-name name) name))))
    (if-let ((symbols (with-temp-buffer
                        (org-mode)
                        prettify-symbols-alist)))
        (let ((begin (alist-get "#+begin_src" symbols nil nil #'string=))
              (end (alist-get "#+end_src" symbols nil nil #'string=)))
          (format
           "pre.src-%s::before { content: '%s %s'; display: block; %s }
          pre.src-%s::after  { content: '%s'; display: block; %s }"
           (or name-str lang-str)
           begin
           lang-str
           (ox-chameleon-reveal--face-to-css 'org-block-begin-line)
           (or name-str lang-str)
           end
           (ox-chameleon-reveal--face-to-css 'org-block-end-line)))
      (format
       "pre.src-%s::before { content: '%s'; display: block; %s }"
       lang-str
       (replace-regexp-in-string "-" " " (capitalize (or name-str lang-str)))
       (ox-chameleon-reveal--face-to-css 'org-block-begin-line)))))

(defun ox-chameleon-reveal--generate-block-names ()
  (let ((loaded org-babel-load-languages))
  (setq loaded
        (cl-loop for lang in org-src-lang-modes
                 do (setf (alist-get (cdr lang) loaded)
                          (list (car lang)
                                (symbol-name (cdr lang))))
                 finally return loaded))

  (string-join
   (cl-loop for lang in loaded
            append
            (if (listp (cdr lang))
                (mapcar (lambda (lang-name)
                          (ox-chameleon-reveal--src-lang-to-css (car lang) lang-name))
                        (cdr lang))
              (list (ox-chameleon-reveal--src-lang-to-css (car lang))))))))

(defun ox-chameleon-reveal--face-to-css (face &optional selector)
  "Generate CSS for FACE with optional SELECTOR."
  (let ((pre (if selector (format "%s {" selector) ""))
        (post (if selector "}" "")))
    (concat pre
            (string-join
             (cl-map 'list (lambda (attr)
                             (let ((val (ox-chameleon--face-attr face (car attr))))
                               (when (engrave-faces--check-nondefault (car attr) val)
                                 (format "%s: %s;" (cdr attr)
                                         (if (eq :weight (car attr))
                                             (engrave-faces-html--css-weight val)
                                           val)))))
                     '((:foreground . "color")
                       (:background . "background")
                       (:weight . "font-weight")
                       (:family . "font-family"))))
            post)))

;;; Advice functions

(defun ox-chameleon-reveal--install (orig-fun info)
  "Detect and configure reveal.js chameleon export."
  (let ((backend (cl-struct-slot-value 'org-export-backend 'name
                                       (plist-get info :back-end))))
    (setq ox-chameleon-reveal--active
          (and (org-export-derived-backend-p backend 're-reveal)
               (equal (plist-get info :reveal-theme) "chameleon")))
    (when ox-chameleon-reveal--active
      (plist-put info :reveal-theme "")
      (unless (plist-get info :html-engraved-theme)
        (plist-put info :html-engraved-theme
                   (or (org-element-map (plist-get info :parse-tree) 'keyword
                         (lambda (keyword)
                           (and (string= (org-element-property :key keyword)
                                        ox-chameleon--theme-keyword)
                                (org-element-property :value keyword)))
                         info t)
                       "t")))))
  (funcall orig-fun info))

(defun ox-chameleon-reveal--inject (type info spec)
  "Inject chameleon CSS into reveal.js head preamble."
  (ignore type spec)
  (when ox-chameleon-reveal--active
    (plist-put info :reveal-head-preamble
               (concat (or (plist-get info :reveal-head-preamble) "")
                       "\n"
                       (ox-chameleon-generate-reveal-colourings info)))))

;;; Setup/Teardown

;;;###autoload
(defun ox-chameleon-reveal-setup ()
  "Enable ox-chameleon for reveal.js exports."
  (interactive)
  (advice-add 'org-export-install-filters :around #'ox-chameleon-reveal--install)
  (advice-add 'org-re-reveal--build-pre-postamble :before #'ox-chameleon-reveal--inject))

(defun ox-chameleon-reveal-teardown ()
  "Disable ox-chameleon for reveal.js exports."
  (interactive)
  (advice-remove 'org-export-install-filters #'ox-chameleon-reveal--install)
  (advice-remove 'org-re-reveal--build-pre-postamble #'ox-chameleon-reveal--inject))

(provide 'ox-chameleon-reveal)
;;; ox-chameleon-reveal.el ends here
