;;; init-copilot.el --- 配置 -*- lexical-binding: t -*-
;;; Commentary:
;;; Code:

;; -------------------------------
;; 配置Copilot作为自动补全工具
;; -------------------------------
(use-package copilot
  :ensure t
  :vc (:url "git@github.com:copilot-emacs/copilot.el"
        :rev :newest
        :branch "main")
  :hook (prog-mode . copilot-mode)
  :init
  (setq copilot-log-max 1024)
  (setq copilot-server-log-level 4)
  :bind (:map copilot-completion-map
          ("<tab>" . 'copilot-accept-completion)
          ("C-TAB" . 'copilot-accept-completion-by-word))
  )
;;(with-eval-after-load 'company
;; 将 copilot 作为 company-mode 的补全源
;;(defvar-local copilot-company-mode-completion-at-point-functions nil)
;;(setq copilot-company-mode-completion-at-point-functions (list #'copilot-complete))
;;(add-to-list 'company-backends 'copilot-company-mode))

;; 登录 Copilot
(add-hook 'prog-mode-hook 'copilot-mode)
(add-hook 'magit-mode-hook (lambda () (copilot-mode -1)))
(add-hook 'dockerfile-ts-mode-hook (lambda () (copilot-mode -1)))
(add-hook 'sql-mode-hook (lambda () (copilot-mode -1)))

(defun my/python-indent-after-completion ()
  (when (eq major-mode 'python-mode)
    (indent-according-to-mode)))

(add-hook 'company-completion-finished-hook #'my/python-indent-after-completion)
(with-eval-after-load 'copilot
  ;; 设置 Copilot 自动缩进
  (advice-add #'copilot-accept-completion :after #'my/python-indent-after-completion)
  ;; 如果 point 在字符串或括号内，就不显示 inline 补全
  ;; (setq copilot-disable-predicates
  ;;   (list
  ;;     ;; 检查是否在字符串或括号内
  ;;     (lambda ()
  ;;       ;; syntax-ppss 第 3 位表示是否在字符串中
  ;;       (or (nth 3 (syntax-ppss))
  ;;         (memq (char-after)            ; 获取光标后第一个字符
  ;;           '(?\" ?\' ?\) ?\})) ))
  ;;     ;; 检查行尾是否有冒号
  ;;     (lambda ()
  ;;       (save-excursion
  ;;         (end-of-line)
  ;;         (eq (char-before) ?:)))))
  )

(use-package copilot-chat)

(provide 'init-copilot)
;;; init-copilot.el ends here
