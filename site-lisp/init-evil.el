;;; init-evil.el --- 配置 -*- coding: utf-8; lexical-binding: t -*-
;;; Commentary:
;;; Code:



(use-package evil
  :init
  ;; 基础配置
  (setq evil-respect-visual-line-mode t)  ; 视觉行模式兼容（如 `gj`/`gk` 按屏幕行移动）
  (setq evil-auto-indent t)              ; 插入新行时自动缩进（类似 Vim 的 `o`/`O`）
  (setq evil-move-cursor-back t)        ; 退出插入模式后光标回退一个字符
  (setq evil-shift-width 4)             ; 缩进宽度为 4 空格
  ;; 替换evil默认的undo
  (setq evil-undo-system 'undo-fu)
  :config
  ;; 修改语法表，将下划线 `_` 视为单词的一部分（方便 `w`/`b` 移动）
  (modify-syntax-entry ?_ "w"))

;; 类似 Vim 的 Leader 键（如空格键）
(use-package evil-leader
  :after evil
  :config
  (global-evil-leader-mode 1)
  (evil-leader/set-leader "<SPC>")
  ;; 自定义 Leader 快捷键（示例：保存文件）
  (evil-leader/set-key "s" 'save-buffer))

;; 支持 Vim 的文本对象（如 `ds"` 删除引号内容）
(use-package evil-surround
  :after evil
  :config (global-evil-surround-mode 1)
;; this macro was copied from here: https://stackoverflow.com/a/22418983/4921402
(defmacro define-and-bind-quoted-text-object (name key start-regex end-regex)
  (let ((inner-name (make-symbol (concat "evil-inner-" name)))
        (outer-name (make-symbol (concat "evil-a-" name))))
    `(progn
       (evil-define-text-object ,inner-name (count &optional beg end type)
         (evil-select-paren ,start-regex ,end-regex beg end type count nil))
       (evil-define-text-object ,outer-name (count &optional beg end type)
         (evil-select-paren ,start-regex ,end-regex beg end type count t))
       (define-key evil-inner-text-objects-map ,key #',inner-name)
       (define-key evil-outer-text-objects-map ,key #',outer-name))))

(define-and-bind-quoted-text-object "pipe" "|" "|" "|")
(define-and-bind-quoted-text-object "slash" "/" "/" "/")
(define-and-bind-quoted-text-object "asterisk" "*" "*" "*")
(define-and-bind-quoted-text-object "dollar" "$" "\\$" "\\$") ;; sometimes your have to escape the regex

  )

;; 显示按键提示（类似 WhichKey）
(use-package which-key
  :config (which-key-mode 1))

;; 支持 Vim 风格的注释（`gc` 操作）
(use-package evil-nerd-commenter
  :after evil
  :bind (:map evil-normal-state-map ("gc" . evilnc-comment-or-uncomment-lines)))

;; 保留 Emacs 的粘贴快捷键（覆盖 Evil 默认绑定）
(with-eval-after-load 'evil-maps
  (define-key evil-insert-state-map (kbd "C-y") 'yank))

(setq expand-region-contract-fast-key "z")
;;(setq evil-default-cursor t)

(setq undo-limit 8000000
      undo-strong-limit 8000000
      undo-outer-limit 8000000)

;; {{ my personal evil optimization which need be manually enabled.
(defun my-evil-ex-command-completion-at-point ()
  "Completion function for ex command history."
  (let* ((start (minibuffer-prompt-end))
         (end (point)))
    ;; ex cmd like "%s" might be regarded as string format option
    (when (string= (buffer-substring-no-properties start (1+ start)) "%")
      (setq start (1+ start)))
    (list start end evil-ex-history)))

(defun my-search-evil-ex-history ()
  "Search `evil-ex-history' to complete ex command."
  (interactive)
  (let (after-change-functions
        (completion-styles '(substring))
        (completion-at-point-functions '(my-evil-ex-command-completion-at-point)))
    (completion-at-point)
    (remove-text-properties (minibuffer-prompt-end) (point-max) '(face nil evil))))

;; You may delete this setup to use Evil NORMAL state always.
(defvar my-initial-evil-state-setup
  '((minibuffer-inactive-mode . emacs)
    (calendar-mode . emacs)
    (special-mode . emacs)
    (grep-mode . emacs)
    (Info-mode . emacs)
    (term-mode . emacs)
    (sdcv-mode . emacs)
    (anaconda-nav-mode . emacs)
    (log-edit-mode . emacs)
    (vc-log-edit-mode . emacs)
    (magit-log-edit-mode . emacs)
    (erc-mode . emacs)
    (diff-mode . emacs)
    (ffip-diff-mode . normal)
    (neotree-mode . emacs)
    (gud-mode . emacs)
    (help-mode . emacs)
    (eshell-mode . emacs)
    (shell-mode . emacs)
    (vterm-mode . emacs)
    (xref--xref-buffer-mode . emacs)
    (epa-key-list-mode . emacs)
    (fundamental-mode . emacs)
    (weibo-timeline-mode . emacs)
    (weibo-post-mode . emacs)
    (woman-mode . emacs)
    (sr-mode . emacs)
    (profiler-report-mode . emacs)
    (dired-mode . emacs)
    (compilation-mode . emacs)
    (speedbar-mode . emacs)
    (ivy-occur-mode . emacs)
    (ffip-file-mode . emacs)
    (ivy-occur-grep-mode . normal)
    (messages-buffer-mode . normal)
    (js2-error-buffer-mode . emacs))
  "Default evil state per major mode.")
;; }}

(with-eval-after-load 'evil
  ;; initial evil state per major mode
  (dolist (p my-initial-evil-state-setup)
    (evil-set-initial-state (car p) (cdr p)))
  ;; TAB key still triggers `evil-ex-completion'.
  (define-key evil-ex-completion-map (kbd "C-d") 'delete-char)

  ;; use `my-search-evil-ex-history' to replace `evil-ex-command-window'
  (define-key evil-ex-completion-map (kbd "C-f") 'forward-char)
  (define-key evil-ex-completion-map (kbd "C-s") 'evil-ex-command-window)
  ;; I use Emacs in terminal which may not support keybinding "C-r" or "M-n"
  (define-key evil-ex-completion-map (kbd "C-r") 'my-search-evil-ex-history)
  (define-key evil-normal-state-map (kbd "M-<left>") 'move-beginning-of-line)
  (define-key evil-normal-state-map (kbd "M-<right>") 'move-end-of-line)
  (define-key evil-insert-state-map (kbd "M-<left>") 'move-beginning-of-line)
  (define-key evil-insert-state-map (kbd "M-<right>") 'move-end-of-line)
  (define-key evil-emacs-state-map  (kbd "M-<left>") 'move-beginning-of-line)
  (define-key evil-emacs-state-map  (kbd "M-<right>") 'move-end-of-line)
  (define-key evil-ex-completion-map (kbd "M-n") 'my-search-evil-ex-history)
  ;; 关闭当前 Buffer，若有未保存内容则提示
  (evil-ex-define-cmd "q" 'kill-current-buffer)
  )

(provide 'init-evil)
;;; init-evil.el ends here
