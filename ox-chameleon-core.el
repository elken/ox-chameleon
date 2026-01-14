;;; ox-chameleon-core.el --- Core functionality for ox-chameleon -*- lexical-binding: t; -*-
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
;; Package-Requires: ((emacs "26.3") (engrave-faces "0.3.1"))
;;
;; This file is not part of GNU Emacs.
;;
;;; Commentary:
;;
;;  Core utilities for ox-chameleon
;;
;;; Code:

(eval-when-compile
  (require 'cl-lib)
  (require 'rx))

(require 'engrave-faces)
(require 'ox)

(defvar engrave-faces-current-preset-style)

(defvar ox-chameleon-snap-fgbg-to-bw nil
  "When non-nil, snap bg/fg colours to black/white when they're close.")

(defvar ox-chameleon-engrave-theme nil
  "An engrave-faces preset to use when generating stylings.
When set to nil, the current theme will be used.
This can be overriden via #+chameleon_theme.")

(defconst ox-chameleon--theme-keyword "CHAMELEON_THEME"
  "Keyword used to set the engrave theme used for the export.")

;; Require modes that provide faces
(when noninteractive
  (require 'highlight-numbers nil t)
  (require 'highlight-quoted nil t)
  (require 'rainbow-delimiters nil t))

;;; Utility functions

(defun ox-chameleon--get-theme (info)
  "Obtain an engraved theme structure based on INFO."
  (let* ((keyword-theme
          (org-element-map (plist-get info :parse-tree) 'keyword
            (lambda (keyword)
              (and (string= (org-element-property :key keyword)
                            ox-chameleon--theme-keyword)
                   (intern (org-element-property :value keyword))))
            info t))
         (theme
          (copy-sequence
           (cond
            (keyword-theme (engrave-faces-get-theme keyword-theme))
            ((and (symbolp ox-chameleon-engrave-theme)
                  (not (eq ox-chameleon-engrave-theme nil)))
             (engrave-faces-get-theme ox-chameleon-engrave-theme))
            ((consp ox-chameleon-engrave-theme)
             ox-chameleon-engrave-theme)
            (t (engrave-faces-get-theme t)))))
         (org-default-extras
          `((org-document-title :short "org-title" :slug "ot" :foreground
             ,(plist-get (alist-get 'font-lock-builtin-face theme) :foreground))
            (org-document-info :short "org-docinfo" :slug "odi" :foreground
                               ,(plist-get (alist-get 'font-lock-builtin-face theme) :foreground))
            (org-link :short "org-link" :slug "ol" :foreground
                      ,(plist-get (alist-get 'link theme) :foreground))
            (org-list-dt :short "org-list" :slug "oli" :foreground
                         ,(plist-get (alist-get 'font-lock-keyword-face theme) :foreground))
            (org-code :short "org-code" :slug "oc" :foreground
                      ,(plist-get (alist-get 'highlight-numbers-number theme) :foreground))
            (org-verbatim :short "org-verbatim" :slug "ov" :foreground
                          ,(plist-get (alist-get 'font-lock-string-face theme) :foreground))
            (org-cite :short "org-cite" :slug "ok" :foreground
                      ,(plist-get (alist-get 'font-lock-function-name-face theme) :foreground)))))
    (dolist (extra org-default-extras)
      (unless (assoc (car extra) theme)
        (push extra theme)))
    theme))

(defun ox-chameleon--face-attr (face attr &optional no-default)
  (if-let ((spec (cdr (assoc face engrave-faces-current-preset-style)))
           (value (plist-get spec attr)))
      value
    (when (and engrave-faces-current-preset-style (not no-default))
      (message "ox-chameleon: %s %s not provided, falling back to current theme."
               face attr)
      (face-attribute face attr nil 'default))))

(defun ox-chameleon--hex-to-srgb (hex)
  (mapcar (lambda (range) (/ (string-to-number (apply #'substring hex range) 16) 255.0))
          '((1 3) (3 5) (5 7))))

(defun ox-chameleon--generate-fgbg-colours ()
  (mapcar (lambda (hex) (substring hex 1))
          (let ((bg (ox-chameleon--face-attr 'default :background))
                (fg (ox-chameleon--face-attr 'default :foreground)))
            (if ox-chameleon-snap-fgbg-to-bw
                (cl-destructuring-bind ((hb sb lb) (hf sf lf))
                    (list (apply #'color-rgb-to-hsl (ox-chameleon--hex-to-srgb bg))
                          (apply #'color-rgb-to-hsl (ox-chameleon--hex-to-srgb fg)))
                  (list (if (and (> lb 0.95) (< (* sb (- 1 lb)) 0.01)) "#ffffff" bg)
                        (if (and (< lf 0.4) (< (* sf lf) 0.1)) "#000000" fg)))
              (list bg fg)))))

(provide 'ox-chameleon-core)
;;; ox-chameleon-core.el ends here
