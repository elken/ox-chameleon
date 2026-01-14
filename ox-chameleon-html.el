;;; ox-chameleon-html.el --- HTML support for ox-chameleon -*- lexical-binding: t; -*-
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
;; Package-Requires: ((emacs "26.3") (ox-chameleon-core "0.0.1"))
;;
;; This file is not part of GNU Emacs.
;;
;;; Commentary:
;;
;;  HTML export support for ox-chameleon
;;
;;; Code:
(require 'ox-chameleon-core)
(require 'ox-html)

(defvar ox-chameleon-html--active nil
  "Whether chameleon is active for current HTML export.")

(defun ox-chameleon-generate-html-colourings (info)
  "Generate the style tag to be inserted into the html <head>."
  (let ((engrave-faces-current-preset-style (ox-chameleon--get-theme info)))
    (require 'engrave-faces-html)
    (concat "<style>"
            (ox-chameleon-html--generate-root-style)
            "body { background: var(--bg); color: var(--fg); font-family: var(--variable-pitch-font);}"
            "pre { font-family: var(--fixed-pitch-font);}"
            (ox-chameleon-html--generate-heading-style)
            (ox-chameleon-html--generate-toc-heading-style)
            (ox-chameleon-html--generate-list-style)
            (ox-chameleon-html--generate-code-style)
            (ox-chameleon-html--face-to-css 'link "a")
            (ox-chameleon-html--face-to-css 'link-visited "a:visited")
            (ox-chameleon-html--face-to-css 'highlight "a:hover")
            "</style>")))

(defun ox-chameleon-html--generate-root-style ()
  (concat
   ":root {"
   (apply #'format "--bg: #%s;\n--fg: #%s;\n" (ox-chameleon--generate-fgbg-colours))
   (ox-chameleon-html--generate-ansi-colours)
   (format "--variable-pitch-font: '%s';\n--fixed-pitch-font: '%s';"
           (ox-chameleon--face-attr 'variable-pitch :family)
           (ox-chameleon--face-attr 'default :family))
   "}"))

(defun ox-chameleon-html--generate-ansi-colours ()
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

(defun ox-chameleon-html--generate-toc-heading-style ()
  (string-join
   (cl-loop for i from 0 to 5
            for selector = "nav " then (format "%sli > ul > " selector)
            append
            (list
             (when (require 'org-superstar nil t)
               (format
                "%sli > a:before { content: '%s '; vertical-align: 5%%; %s}"
                selector
                (with-temp-buffer
                  (insert-char (org-superstar--hbullet 1))
                  (buffer-string))
                (ox-chameleon-html--face-to-css
                 (intern (format "outline-%s" (+ i 1))))))
             (ox-chameleon-html--face-to-css
              (intern (format "outline-%s" (+ i 1)))
              (concat selector "li > a"))))))

(defun ox-chameleon-html--generate-heading-style ()
  (string-join
   (cl-loop for i from 1 to 5
            collect (ox-chameleon-html--face-to-css
                     (intern (format "outline-%s" i))
                     (format "h%s" i)))))

(defun ox-chameleon-html--generate-list-style ()
  (concat
   (ox-chameleon-html--face-to-css 'org-list-dt "ul, ol")
   (ox-chameleon-html--face-to-css 'org-list-dt "li::marker")))

(defun ox-chameleon-html--generate-rainbow-parens ()
  (when (require 'rainbow-delimiters nil t)
    (string-join
     (cl-loop for i from 1 to 9
              collect (ox-chameleon-html--face-to-css
                       (intern (format "rainbow-delimiters-depth-%s-face" i))
                       (format ".org-rainbow-delimiters-depth-%s" i))))))

(defun ox-chameleon-html--generate-code-style ()
  (concat
   (ox-chameleon-html--face-to-css 'org-block ".org-src-container")
   (ox-chameleon-html--face-to-css 'highlight-quoted-symbol ".org-highlight-quoted-symbol")
   (ox-chameleon-html--face-to-css 'highlight-quoted-quote ".org-highlight-quoted-quote")
   (ox-chameleon-html--face-to-css 'highlight-numbers-number ".org-highlight-numbers-number")
   (ox-chameleon-html--generate-code-style-font-lock)
   (ox-chameleon-html--generate-rainbow-parens)
   (ox-chameleon-html--generate-block-names)))

(defun ox-chameleon-html--src-lang-to-css (lang &optional name)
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
           (ox-chameleon-html--face-to-css 'org-block-begin-line)
           (or name-str lang-str)
           end
           (ox-chameleon-html--face-to-css 'org-block-end-line)))
      (format
       "pre.src-%s::before { content: '%s'; display: block; %s }"
       lang-str
       (replace-regexp-in-string "-" " " (capitalize (or name-str lang-str)))
       (ox-chameleon-html--face-to-css 'org-block-begin-line)))))

(defun ox-chameleon-html--generate-block-names ()
  (let ((loaded org-babel-load-languages))
  (setq loaded
        (cl-loop for lang in org-src-lang-modes
                 when (alist-get (cdr lang) loaded)
                 do (setf (alist-get (cdr lang) loaded)
                          (list (car lang)
                                (symbol-name (cdr lang))))
                 finally return loaded))

  (string-join
   (cl-loop for lang in loaded
            append
            (if (listp (cdr lang))
                (mapcar (lambda (lang-name)
                          (ox-chameleon-html--src-lang-to-css (car lang) lang-name))
                        (cdr lang))
              (list (ox-chameleon-html--src-lang-to-css (car lang))))))))

(defun ox-chameleon-html--generate-code-style-font-lock ()
  (string-join
   (mapcar (lambda (face)
             (ox-chameleon-html--face-to-css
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

(defun ox-chameleon-html--face-to-css (face &optional selector)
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

(defun ox-chameleon-html--install (orig-fun info)
  "Detect and configure HTML chameleon export."
  (setq ox-chameleon-html--active
        (and (org-export-derived-backend-p
              (cl-struct-slot-value 'org-export-backend 'name
                                   (plist-get info :back-end))
              'html)
             (string-match-p "chameleon" (or (plist-get info :html-content-class) ""))))
  (when ox-chameleon-html--active
    (plist-put info :html-content-class
               (concat (plist-get info :html-content-class)
                       " "
                       (symbol-name (car custom-enabled-themes))))
    (unless (plist-get info :html-engraved-theme)
      (plist-put info :html-engraved-theme
                 (or (org-element-map (plist-get info :parse-tree) 'keyword
                       (lambda (keyword)
                         (and (string= (org-element-property :key keyword)
                                      ox-chameleon--theme-keyword)
                              (org-element-property :value keyword)))
                       info t)
                     "t"))))
  (funcall orig-fun info))

(defun ox-chameleon-html--inject (orig-fn info)
  "Inject chameleon CSS into HTML head."
  (when ox-chameleon-html--active
    (plist-put info :html-head-extra (ox-chameleon-generate-html-colourings info)))
  (funcall orig-fn info))

;;; Setup/Teardown

;;;###autoload
(defun ox-chameleon-html-setup ()
  "Enable ox-chameleon for HTML exports."
  (interactive)
  (advice-add 'org-export-install-filters :around #'ox-chameleon-html--install)
  (advice-add 'org-html--build-head :around #'ox-chameleon-html--inject))

(defun ox-chameleon-html-teardown ()
  "Disable ox-chameleon for HTML exports."
  (interactive)
  (advice-remove 'org-export-install-filters #'ox-chameleon-html--install)
  (advice-remove 'org-html--build-head #'ox-chameleon-html--inject))

(provide 'ox-chameleon-html)
;;; ox-chameleon-html.el ends here
