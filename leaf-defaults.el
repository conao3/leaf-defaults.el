;;; leaf-defaults.el --- Awesome leaf config collections  -*- lexical-binding: t; -*-

;; Copyright (C) 2020  Naoya Yamashita

;; Author: Naoya Yamashita <conao3@gmail.com>
;; Version: 0.0.1
;; Keywords: convenience
;; Package-Requires: ((emacs "26.1") (leaf "4.5.5") (leaf-keywords "2.0.8"))
;; URL: https://github.com/conao3/leaf-defaults.el

;; This program is free software: you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <http://www.gnu.org/licenses/>.

;;; Commentary:

;; Awesome leaf config collections.


;;; Code:

(require 'cl-lib)
(require 'leaf)
(require 'leaf-keywords)

(defconst leaf-defaults--presets
  '(company cus-edit cus-start ddskk-posframe delsel files flycheck
    ivy leaf-keywords paren posframe simple skk startup)
  "Package names with bundled presets.")

(defconst leaf-defaults--bundles
  '((base cus-edit cus-start delsel files paren simple startup flycheck company))
  "Bundled presets grouped by bundle name, in application order.")

(defun leaf-defaults-available-presets (&optional bundle)
  "Return a list of built-in preset package symbols.
With BUNDLE, return the presets in that bundle in application order.
Signal a user error for an unknown BUNDLE.  The returned list is a copy.
This function does not load or apply any presets."
  (copy-sequence
   (if bundle
       (cdr (or (assq bundle leaf-defaults--bundles)
                (user-error "Unknown leaf defaults bundle: %S" bundle)))
     leaf-defaults--presets)))

(defun leaf-defaults-available-bundles ()
  "Return a list of built-in bundle symbols without loading any presets."
  (mapcar #'car leaf-defaults--bundles))

(defun leaf-defaults--provider-name (package provider)
  "Return the qualified name of PROVIDER for PACKAGE."
  (format "%s/%s" (if (eq provider t) 'leaf provider) package))

(defun leaf-defaults--provider-function (package provider)
  "Return the function symbol for PROVIDER's preset for PACKAGE."
  (intern (concat "leaf-keywords-defaults--"
                  (leaf-defaults--provider-name package provider))))

(dolist (name leaf-defaults--presets)
  (autoload (leaf-defaults--provider-function name t) "leaf-defaults-recipe"))

(defconst leaf-defaults--base-bundle-entry 'leaf-defaults-recipe--leaf-defaults/base
  "Legacy entry point for applying the base bundle.")

(autoload leaf-defaults--base-bundle-entry "leaf-defaults-recipe")

(defgroup leaf-defaults nil
  "Awesome leaf config collections."
  :group 'convenience
  :link '(url-link :tag "Github" "https://github.com/conao3/leaf-defaults.el"))

(defcustom leaf-defaults-before-protection
  (leaf-list
   :convert-defaults `((defun ,(car leaf--value) () ,(cdr leaf--value) ,@leaf--body)))
  "Additional `leaf-keywords' before protection.
:disabled <this place> :leaf-protect"
  :set #'leaf-keywords-set-keywords
  :type 'sexp
  :group 'leaf-defaults)

(defcustom leaf-defaults-after-conditions
  (leaf-list
   :defaults `(,@(mapcar (lambda (elm) `(,elm)) leaf--value) ,@leaf--body))
  "Additional `leaf-keywords' after conditional branching.
:when :unless :if ... :ensure <this place> :after"
  :set #'leaf-keywords-set-keywords
  :type 'sexp
  :group 'leaf-defaults)

(defcustom leaf-defaults-normalize
  '(((eq leaf--key :defaults)
     (let ((providers (leaf-flatten leaf--value)))
       (when (car providers)
         (delete-dups
          (mapcar (lambda (provider)
                    (leaf-defaults--provider-function leaf--name provider))
                  (delq nil providers))))))

    ((eq leaf--key :convert-defaults)
     (let ((provider (car leaf--value)))
       (cons (leaf-defaults--provider-function leaf--name provider)
             (format "Default config for %s."
                     (leaf-defaults--provider-name leaf--name provider))))))
  "Additional `leaf-normalize'."
  :set #'leaf-keywords-set-normalize
  :type 'sexp
  :group 'leaf-defaults)

(defvar leaf-defaults-init-frg nil)

(defvar leaf-defaults--registered nil
  "Entries last added to each `leaf-keywords' extension variable.")

;;;###autoload
(defun leaf-defaults-init (&optional force)
  "Add the :defaults and :convert-defaults keywords to `leaf'.
If FORCE is non-nil, replace the previous registrations with current settings."
  (when (or force (not leaf-defaults-init-frg))
    (dolist (entry '((leaf-keywords-before-protection . leaf-defaults-before-protection)
                     (leaf-keywords-after-conditions . leaf-defaults-after-conditions)
                     (leaf-keywords-normalize . leaf-defaults-normalize)))
      (let* ((target (car entry))
             (previous (alist-get target leaf-defaults--registered))
             (current (copy-tree (symbol-value (cdr entry))))
             (entries (symbol-value target))
             ;; Prefer the original objects.  After copy-tree, match only
             ;; one complete block so unrelated equal rules stay in place.
             (start (and previous
                         (or (cl-search previous entries :test #'eq)
                             (cl-search previous entries :test #'equal)))))
        (when start
          (setq entries (append (cl-subseq entries 0 start)
                                (nthcdr (+ start (length previous)) entries))))
        (set target (append current entries))
        (setf (alist-get target leaf-defaults--registered) current)))
    (leaf-keywords-init))

  (setq leaf-defaults-init-frg t))

(provide 'leaf-defaults)

;;; leaf-defaults.el ends here
