;;; leaf-defaults-tests.el --- Test definitions for leaf-defaults  -*- lexical-binding: t; -*-

;; Copyright (C) 2019  Naoya Yamashita

;; Author: Naoya Yamashita <conao3@gmail.com>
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

;; Test definitions for `leaf-defaults'.


;;; Code:

(require 'cort)
(require 'cl-lib)
(require 'leaf)
(require 'leaf-keywords)
(require 'leaf-defaults)

(setq leaf-expand-minimally t)
(leaf-defaults-init)

(cort-deftest-generate leaf/defaults :macroexpand
  '(((leaf helm
       :ensure t
       :defaults t)
     (prog1 'helm
       (leaf-handler-package helm helm nil)
       (leaf-keywords-defaults--leaf/helm)))

    ((leaf helm
       :when nil
       :ensure t
       :defaults t)
     (prog1 'helm
       (when nil
         (leaf-handler-package helm helm nil)
         (leaf-keywords-defaults--leaf/helm))))

    ((leaf helm
       :ensure t
       :defaults community)
     (prog1 'helm
       (leaf-handler-package helm helm nil)
       (leaf-keywords-defaults--community/helm)))

    ((leaf helm
       :ensure t
       :defaults community local)
     (prog1 'helm
       (leaf-handler-package helm helm nil)
       (leaf-keywords-defaults--community/helm)
       (leaf-keywords-defaults--local/helm)))

    ((leaf helm
       :ensure t
       :defaults community
       :defaults local)
     (prog1 'helm
       (leaf-handler-package helm helm nil)
       (leaf-keywords-defaults--community/helm)
       (leaf-keywords-defaults--local/helm)))

    ((leaf paren
       :defaults (t nil "leaf") leaf
       :defaults community "community" local)
     (prog1 'paren
       (leaf-keywords-defaults--leaf/paren)
       (leaf-keywords-defaults--community/paren)
       (leaf-keywords-defaults--local/paren)))

    ((leaf helm
       :ensure t
       :defaults nil
       :defaults community
       :defaults local)
     (prog1 'helm
       (leaf-handler-package helm helm nil)))))

(cort-deftest leaf-defaults/preset-catalog
  '((:equal
     (let* ((recipe-loaded (featurep 'leaf-defaults-recipe))
            (presets (leaf-defaults-available-presets))
            (bundles (leaf-defaults-available-bundles))
            (base (leaf-defaults-available-presets 'base)))
       (setcar presets 'changed)
       (setcar bundles 'changed)
       (setcar base 'changed)
       (list (leaf-defaults-available-presets)
             (leaf-defaults-available-bundles)
             (leaf-defaults-available-presets 'base)
             (eq recipe-loaded (featurep 'leaf-defaults-recipe))
             (condition-case nil
                 (leaf-defaults-available-presets 'unknown)
               (user-error 'unknown))))
     '((company cus-edit cus-start ddskk-posframe delsel files flycheck
                ivy leaf-keywords paren posframe simple skk startup)
       (base)
       (cus-edit cus-start delsel files paren simple startup flycheck company)
       t unknown))))

(cort-deftest leaf-defaults/bundled-preset
  '((:equal
     (progn
       (require 'paren)
       (cl-letf (((symbol-function 'show-paren-mode) #'ignore))
         (let ((show-paren-delay 0.5))
           (eval '(leaf paren :defaults t))
           show-paren-delay)))
     0.1)))

(cort-deftest leaf-defaults/base-bundle
  '((:equal
     (progn
       (require 'leaf-defaults-recipe)
       (let ((packages (leaf-defaults-available-presets))
             providers
             calls)
         (dolist (package packages)
           (let ((provider (intern (format "leaf-keywords-defaults--leaf/%s" package))))
             (when (and (fboundp provider)
                        (not (autoloadp (symbol-function provider))))
               (push (cons provider (symbol-function provider)) providers))))
         (unwind-protect
             (progn
               (dolist (entry providers)
                 (let ((provider (car entry)))
                   (fset provider
                         (apply-partially (lambda (name) (push name calls)) provider))))
               (leaf-defaults-recipe--leaf-defaults/base)
               (list (= (length providers) (length packages)) (nreverse calls)))
           (dolist (entry providers)
             (fset (car entry) (cdr entry))))))
     '(t (leaf-keywords-defaults--leaf/cus-edit
          leaf-keywords-defaults--leaf/cus-start
          leaf-keywords-defaults--leaf/delsel
          leaf-keywords-defaults--leaf/files
          leaf-keywords-defaults--leaf/paren
          leaf-keywords-defaults--leaf/simple
          leaf-keywords-defaults--leaf/startup
          leaf-keywords-defaults--leaf/flycheck
          leaf-keywords-defaults--leaf/company)))))

(defvar leaf-defaults-test--calls nil
  "Providers invoked during the custom preset test.")

(cort-deftest leaf-defaults/custom-providers
  '((:equal
     (let ((leaf-defaults-test--calls nil))
       (cl-letf (((symbol-function 'leaf-keywords-defaults--local/preset-test) nil)
                 ((symbol-function 'leaf-keywords-defaults--leaf/preset-test) nil))
         (eval '(leaf preset-test
                  :convert-defaults local
                  :config (push 'local leaf-defaults-test--calls)))
         (eval '(leaf preset-test
                  :convert-defaults t
                  :config (push 'built-in leaf-defaults-test--calls)))
         (eval '(leaf preset-test :when nil :defaults local t))
         (eval '(leaf preset-test :defaults nil local t))
         (eval '(leaf preset-test :defaults "local" t local leaf))
         (nreverse leaf-defaults-test--calls)))
     '(local built-in))))

(cort-deftest leaf-defaults/cus-start-without-gui-modes
  '((:equal
     (let ((original-indent-tabs-mode (default-value 'indent-tabs-mode))
           settings translated)
       (unwind-protect
           (cl-letf (((symbol-function 'tool-bar-mode) nil)
                     ((symbol-function 'scroll-bar-mode) nil)
                     ((symbol-function 'customize-set-variable)
                      (lambda (variable value &rest _)
                        (push (cons variable value) settings)))
                     ((symbol-function 'keyboard-translate)
                      (lambda (from to) (setq translated (list from to)))))
             (eval '(leaf cus-start :defaults t)))
         (setq-default indent-tabs-mode original-indent-tabs-mode))
       (list (assq 'tool-bar-mode settings)
             (assq 'scroll-bar-mode settings)
             (assq 'text-quoting-style settings)
             translated))
     '(nil nil (text-quoting-style . straight) (8 127)))))

(cort-deftest leaf-defaults/cus-start-short-answers
  '((:equal
     (let ((original-indent-tabs-mode (default-value 'indent-tabs-mode))
           settings)
       (unwind-protect
           (cl-letf (((symbol-function 'yes-or-no-p) (symbol-function 'yes-or-no-p))
                     ((symbol-function 'customize-set-variable)
                      (lambda (variable value &rest _)
                        (push (cons variable value) settings)))
                     ((symbol-function 'keyboard-translate) #'ignore))
             (eval '(leaf cus-start :defaults t))
             (if (boundp 'use-short-answers)
                 (cdr (assq 'use-short-answers settings))
               (eq (symbol-function 'yes-or-no-p) 'y-or-n-p)))
         (setq-default indent-tabs-mode original-indent-tabs-mode)))
     t)))

(cort-deftest leaf-defaults/runtime-paths
  '((:equal
     (let ((user-emacs-directory (file-name-as-directory
                                  (make-temp-file "leaf-defaults-test-" t)))
           (auto-save-timeout auto-save-timeout)
           (auto-save-interval auto-save-interval)
           custom-file auto-save-list-file-prefix
           auto-save-file-name-transforms backup-directory-alist
           version-control delete-old-versions)
       (unwind-protect
           (progn
             (eval '(leaf cus-edit :defaults t))
             (eval '(leaf files :defaults t))
             (eval '(leaf startup :defaults t))
             (list (file-relative-name custom-file user-emacs-directory)
                   (file-relative-name auto-save-list-file-prefix user-emacs-directory)
                   (file-relative-name (cadar auto-save-file-name-transforms)
                                       user-emacs-directory)
                   (file-relative-name
                    (assoc-default "/tmp/leaf-example" backup-directory-alist #'string-match)
                    user-emacs-directory)
                   (assoc-default "/ssh:example.com:/leaf-example" backup-directory-alist
                                  #'string-match)
                   (file-directory-p (cadar auto-save-file-name-transforms))))
         (delete-directory user-emacs-directory t)))
     '("custom.el" "backup/.saves-" "backup/" "backup" nil t))))

(cort-deftest leaf-defaults/ddskk-after-skk
  '((:equal
     (let ((package-selected-packages nil)
           enabled)
       (cl-letf (((symbol-value 'features) (cons 'skk (remq 'ddskk features)))
                 ((symbol-function 'package-installed-p) (lambda (&rest _) t))
                 ((symbol-function 'ddskk-posframe-mode)
                  (lambda (arg) (setq enabled arg))))
         (eval '(leaf ddskk-posframe :defaults t)))
       enabled)
     1)))

(cort-deftest-generate leaf/convert-defaults :macroexpand
  '(((leaf leaf
       :convert-defaults t
       :preface
       (leaf-pre-init)
       (leaf-pre-init-after)
       :when (some-condition)
       :require t
       :init (package-preconfig)
       :config (package-init))
     (prog1 'leaf
       (defun leaf-keywords-defaults--leaf/leaf ()
         "Default config for leaf/leaf."
         (leaf-pre-init)
         (leaf-pre-init-after)
         (when
             (some-condition)
           (package-preconfig)
           (require 'leaf)
           (package-init)))))))

(cort-deftest leaf-defaults/force-init
  '((:equal
     (let ((leaf-defaults--registered (copy-alist leaf-defaults--registered))
           (leaf-keywords-before-protection leaf-keywords-before-protection)
           (leaf-keywords-after-conditions leaf-keywords-after-conditions)
           (leaf-keywords-normalize leaf-keywords-normalize)
           (leaf-keywords leaf-keywords)
           (leaf-normalize leaf-normalize))
       (let* ((form '(leaf example :convert-defaults t :config (ignore)))
              (expected (macroexpand-1 form)))
         (leaf-defaults-init t)
         (leaf-defaults-init t)
         (list (equal (macroexpand-1 form) expected)
               (let ((leaf-defaults-before-protection nil))
                 (leaf-defaults-init t)
                 (memq :convert-defaults leaf-keywords)))))
     '(t nil))))

(cort-deftest leaf-defaults/force-init-copied-rules
              '((:equal
                 (let* ((leaf-defaults--registered (copy-alist leaf-defaults--registered))
                        (leaf-keywords-before-protection leaf-keywords-before-protection)
                        (leaf-keywords-after-conditions leaf-keywords-after-conditions)
                        (leaf-keywords--installed-keywords leaf-keywords--installed-keywords)
                        (leaf-keywords--installed-normalize leaf-keywords--installed-normalize)
                        (leaf-keywords leaf-keywords)
                        (leaf-normalize leaf-normalize)
                        (foreign (list (copy-tree (cadr leaf-defaults-normalize))
                                       '((eq leaf--key :other) nil)))
                        (leaf-keywords-normalize
                         (cons (car foreign) (append (copy-tree leaf-defaults-normalize)
                                                     (cdr foreign))))
                        (leaf-defaults-normalize nil))
                   (leaf-defaults-init t)
                   (leaf-defaults-init t)
                   (list (equal leaf-keywords-normalize foreign)
                         (equal leaf-normalize (append foreign leaf-keywords-raw-normalize))))
                 '(t t))))

(cort-deftest leaf-defaults/posframe-after-graphic-frame
  '((:equal
     (progn
       (require 'leaf-defaults-recipe)
       (let ((after-make-frame-functions nil)
             (package-selected-packages nil)
             (original-require (symbol-function 'require))
             as-daemon graphic terminal-hook terminal-loads
             (loads 0))
         (cl-letf (((symbol-value 'features) (remq 'posframe features))
                   ((symbol-function 'daemonp) (lambda () as-daemon))
                   ((symbol-function 'display-graphic-p) (lambda (&optional _) graphic))
                   ((symbol-function 'package-installed-p) (lambda (&rest _) t))
                   ((symbol-function 'require)
                    (lambda (feature &rest args)
                      (if (eq feature 'posframe)
                          (progn (cl-incf loads) (provide feature))
                        (apply original-require feature args)))))
           (eval '(leaf posframe :defaults t))
           (setq terminal-hook after-make-frame-functions
                 as-daemon t)
           (eval '(leaf posframe :defaults t))
           (run-hook-with-args 'after-make-frame-functions (selected-frame))
           (setq terminal-loads loads
                 graphic t)
           (run-hook-with-args 'after-make-frame-functions (selected-frame))
           (run-hook-with-args 'after-make-frame-functions (selected-frame))
           (list terminal-hook terminal-loads loads after-make-frame-functions))))
     '(nil 0 1 nil))))

;;; leaf-defaults-tests.el ends here
