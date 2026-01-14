;;; ox-chameleon-latex.el --- LaTeX/Beamer support for ox-chameleon -*- lexical-binding: t; -*-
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
;;  LaTeX and Beamer export support for ox-chameleon
;;
;;; Code:

(require 'ox-chameleon-core)
(require 'ox-latex)

(defvar ox-chameleon-latex--active nil
  "Whether chameleon is active for current LaTeX export.")

(defun ox-chameleon-generate-latex-colourings (info)
  (let ((engrave-faces-current-preset-style (ox-chameleon--get-theme info)))
    (concat
     "\n%% make document follow Emacs theme\n"
     (apply #'format "\n\\definecolor{obg}{HTML}{%s}\n\\definecolor{ofg}{HTML}{%s}\n"
            (ox-chameleon--generate-fgbg-colours))
     (ox-chameleon-latex--generate-heading-colourings)
     (ox-chameleon-latex--generate-text-colourings)
     (if (plist-get info :beamer-theme)
         (if (string-match-p "default$" (plist-get info :beamer-theme))
             (ox-chameleon-latex--generate-beamer-colourings)
           (ox-chameleon-latex--generate-beamer-themed-colourings))
       (concat "\n\\pagecolor{obg}\n\\color{ofg}\n"
               (ox-chameleon-latex--generate-koma-structural-colourings)))
     (ox-chameleon-latex--generate-src-colourings)
     "\n%% end customisations\n\n")))

(defun ox-chameleon-latex--generate-text-colourings ()
  (apply #'format
         "
%% textual elements

\\definecolor{link}{HTML}{%s}
\\colorlet{url}{link}
\\definecolor{cite}{HTML}{%s}
\\definecolor{itemlabel}{HTML}{%s}
\\definecolor{code}{HTML}{%s}
\\definecolor{verbatim}{HTML}{%s}

\\DeclareTextFontCommand{\\texttt}{\\color{code}\\ttfamily}

\\let\\oldverb\\verb
\\def\\verb{\\bgroup\\color{verbatim}\\oldverb}
\\makeatletter
\\let\\verb@oldegroup\\verb@egroup
\\def\\verb@egroup{\\verb@oldegroup\\egroup}
\\makeatother
"
         (mapcar (lambda (hex) (substring hex 1))
                 (list
                  (ox-chameleon--face-attr 'org-link :foreground)
                  (ox-chameleon--face-attr 'org-cite :foreground)
                  (ox-chameleon--face-attr 'org-list-dt :foreground)
                  (ox-chameleon--face-attr 'org-code :foreground)
                  (ox-chameleon--face-attr 'org-verbatim :foreground)))))

(defun ox-chameleon-latex--generate-src-colourings ()
  (apply #'format
         "
%% code blocks

\\definecolor{codebackground}{HTML}{%s}
\\colorlet{EFD}{ofg}
\\definecolor{codeborder}{HTML}{%s}
"
         (mapcar (lambda (hex) (substring hex 1))
                 (list (ox-chameleon--face-attr 'org-block :background)
                       (if (featurep 'doom-themes)
                           (doom-blend (ox-chameleon--face-attr 'org-block :background)
                                       (ox-chameleon--face-attr 'default :foreground)
                                       0.95)
                         (ox-chameleon--face-attr 'shadow :foreground))))))

(defun ox-chameleon-latex--generate-heading-colourings ()
  (apply #'format
         "
%% heading colours
\\definecolor{documentTitle}{HTML}{%s}
\\definecolor{documentInfo}{HTML}{%s}
\\definecolor{level1}{HTML}{%s}
\\definecolor{level2}{HTML}{%s}
\\definecolor{level3}{HTML}{%s}
\\definecolor{level4}{HTML}{%s}
\\definecolor{level5}{HTML}{%s}
\\definecolor{level6}{HTML}{%s}
\\definecolor{level7}{HTML}{%s}
\\definecolor{level8}{HTML}{%s}
"
         (mapcar (lambda (hex) (substring hex 1))
                 (list
                  (ox-chameleon--face-attr 'org-document-title :foreground)
                  (ox-chameleon--face-attr 'org-document-info :foreground)
                  (ox-chameleon--face-attr 'outline-1 :foreground)
                  (ox-chameleon--face-attr 'outline-2 :foreground)
                  (ox-chameleon--face-attr 'outline-3 :foreground)
                  (ox-chameleon--face-attr 'outline-4 :foreground)
                  (ox-chameleon--face-attr 'outline-5 :foreground)
                  (ox-chameleon--face-attr 'outline-6 :foreground)
                  (ox-chameleon--face-attr 'outline-7 :foreground)
                  (ox-chameleon--face-attr 'outline-8 :foreground)))))

(defun ox-chameleon-latex--generate-koma-structural-colourings ()
  (format
   "
%% structural elements

\\addtokomafont{title}{\\color{documentTitle}}
\\addtokomafont{author}{\\color{documentInfo}}
\\addtokomafont{date}{\\color{documentInfo}}
\\addtokomafont{section}{\\color{level1}}
\\newkomafont{sectionprefix}{\\color{level1}}
\\addtokomafont{subsection}{\\color{level2}}
\\newkomafont{subsectionprefix}{\\color{level2}}
\\addtokomafont{subsubsection}{\\color{level3}}
\\newkomafont{subsubsectionprefix}{\\color{level3}}
\\addtokomafont{paragraph}{\\color{level4}}
\\newkomafont{paragraphprefix}{\\color{level4}}
\\addtokomafont{subparagraph}{\\color{level5}}
\\newkomafont{subparagraphprefix}{\\color{level5}}

%% list labels

\\renewcommand{\\labelitemi}{\\textcolor{itemlabel}{\\textbullet}}
\\renewcommand{\\labelitemii}{\\textcolor{itemlabel}{\\normalfont\\bfseries \\textendash}}
\\renewcommand{\\labelitemiii}{\\textcolor{itemlabel}{\\textasteriskcentered}}
\\renewcommand{\\labelitemiv}{\\textcolor{itemlabel}{\\textperiodcentered}}

\\renewcommand{\\labelenumi}{\\textcolor{itemlabel}{\\theenumi.}}
\\renewcommand{\\labelenumii}{\\textcolor{itemlabel}{(\\theenumii)}}
\\renewcommand{\\labelenumiii}{\\textcolor{itemlabel}{\\theenumiii.}}
\\renewcommand{\\labelenumiv}{\\textcolor{itemlabel}{\\theenumiv.}}
"
   (substring (ox-chameleon--face-attr 'org-list-dt :foreground) 1)))

(defun ox-chameleon-latex--generate-beamer-themed-colourings ()
  (let ((builtin-fg (substring (ox-chameleon--face-attr 'font-lock-builtin-face :foreground) 1))
        (varname-fg (substring (ox-chameleon--face-attr 'font-lock-variable-name-face :foreground) 1))
        (link-fg (substring (ox-chameleon--face-attr 'org-link :foreground) 1))
        (ol-3-fg (substring (ox-chameleon--face-attr 'outline-3 :foreground) 1))
        (default-fg (substring (ox-chameleon--face-attr 'default :foreground) 1)))
    (format
     "
%% beamer

\\definecolor{builtin}{HTML}{%s}
\\definecolor{varname}{HTML}{%s}

\\NewCommandCopy{\\oldusetheme}{\\usetheme}
\\renewcommand*{\\usetheme}[2][]{\\oldusetheme[#1]{#2}
  \\setbeamercolor{title separator}{fg=documentTitle}
  \\setbeamercolor{progress bar}{fg=documentTitle}
  \\setbeamercolor{progress bar in head/foot}{fg=documentTitle}
  \\setbeamercolor{progress bar in section page}{fg=documentTitle}

  \\setbeamercolor{normal text}{fg=ofg, bg=obg}
  \\setbeamercolor{alerted text}{fg=%s}
  \\setbeamercolor*{item}{fg=itemlabel}
%s
}

\\usepackage{etoolbox}
\\makeatletter
\\patchcmd{\\beamer@section}{%%
  \\edef\\insertsectionhead{\\noexpand\\hyperlink{Navigation\\the\\c@page}{\\unexpanded{#1}}}}{%%
  \\edef\\insertsectionhead{\\begingroup\\noexpand\\hypersetup{hidelinks}\\noexpand\\hyperlink{Navigation\\the\\c@page}{\\unexpanded{#1}}\\endgroup}}
\\makeatother
"
     builtin-fg
     varname-fg
     (if (or (string= builtin-fg ol-3-fg)
             (string= builtin-fg link-fg)
             (string= builtin-fg default-fg))
         "varname" "builtin")
     (pcase org-beamer-theme
       ((rx "metropolis" line-end)
        (format
         "  \\setbeamercolor{block title}{fg=%s, bg=}"
         (if (string= builtin-fg ol-3-fg)
             "level1" "level3")))
       (_ "  \\setbeamercolor{title}{fg=documentTitle, bg=obg}
  \\setbeamercolor{titlelike}{fg=ofg, bg=obg}
  \\setbeamercolor{section title}{fg=level1, bg=obg}
  \\setbeamercolor{frametitle}{fg=level2, bg=ofg!15!obg}
  \\setbeamercolor{block title}{fg=level3, bg=}")))))

(defun ox-chameleon-latex--generate-beamer-colourings ()
  (format
   "
%% beamer

\\definecolor{builtin}{HTML}{%s}

\\setbeamercolor{title}{fg=documentTitle, bg=}
\\setbeamercolor{titlelike}{fg=ofg, bg=}
\\setbeamercolor{section title}{fg=level1, bg=}
\\setbeamercolor{frametitle}{fg=level2, bg=}
\\setbeamercolor{block title}{fg=ofg, bg=}

\\setbeamercolor{title separator}{fg=builtin}
\\setbeamercolor{progress bar}{fg=builtin}

\\setbeamercolor{normal text}{fg=ofg, bg=obg}
\\setbeamercolor{alerted text}{fg=builtin}%s
\\setbeamercolor*{item}{fg=itemlabel}

\\setbeamercolor{navigation symbols}{fg=ofg!50!obg, bg=ofg!30!obg}
"
   (substring (ox-chameleon--face-attr 'font-lock-builtin-face :foreground) 1)
   (if (eq 'italic (ox-chameleon--face-attr 'font-lock-builtin-face :slant))
       "\n\\setbeamerfont{alerted text}{series=\\bfseries}"
     "")))

;;; Advice functions

(defun ox-chameleon-latex--install (orig-fun info)
  "Detect and configure LaTeX/Beamer chameleon export."
  (let ((backend (cl-struct-slot-value 'org-export-backend 'name
                                       (plist-get info :back-end))))
    (setq ox-chameleon-latex--active
          (or (and (org-export-derived-backend-p backend 'beamer)
                   (equal (plist-get info :beamer-theme) "chameleon"))
              (and (org-export-derived-backend-p backend 'latex)
                   (equal (plist-get info :latex-class) "chameleon"))))
    (when ox-chameleon-latex--active
      (cond
       ((org-export-derived-backend-p backend 'beamer)
        (plist-put info :beamer-theme org-beamer-theme)
        (when (equal (plist-get info :latex-class) "chameleon")
          (plist-put info :latex-class "beamer")))
       ((org-export-derived-backend-p backend 'latex)
        (plist-put info :latex-class org-latex-default-class)))
      (unless (plist-get info :latex-engraved-theme)
        (plist-put info :latex-engraved-theme
                   (or (org-element-map (plist-get info :parse-tree) 'keyword
                         (lambda (keyword)
                           (and (string= (org-element-property :key keyword)
                                        ox-chameleon--theme-keyword)
                                (org-element-property :value keyword)))
                         info t)
                       "t")))))
  (funcall orig-fun info))

(defun ox-chameleon-latex--inject (orig-fn info &optional template snippet?)
  "Inject chameleon LaTeX preamble."
  (if (and ox-chameleon-latex--active (not snippet?))
      (concat (funcall orig-fn info template snippet?)
              (ox-chameleon-generate-latex-colourings info))
    (funcall orig-fn info template snippet?)))

;;; Setup/Teardown

;;;###autoload
(defun ox-chameleon-latex-setup ()
  "Enable ox-chameleon for LaTeX and Beamer exports."
  (interactive)
  (advice-add 'org-export-install-filters :around #'ox-chameleon-latex--install)
  (advice-add 'org-latex-make-preamble :around #'ox-chameleon-latex--inject))

(defun ox-chameleon-latex-teardown ()
  "Disable ox-chameleon for LaTeX and Beamer exports."
  (interactive)
  (advice-remove 'org-export-install-filters #'ox-chameleon-latex--install)
  (advice-remove 'org-latex-make-preamble #'ox-chameleon-latex--inject))

(provide 'ox-chameleon-latex)
;;; ox-chameleon-latex.el ends here
