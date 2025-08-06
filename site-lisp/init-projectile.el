;;; init-projectile.el --- 配置 -*- lexical-binding: t -*-
;;; Commentary:
;;; Code:

(use-package projectile
  :ensure t
  :init
  (setq projectile-project-search-path '("~/codes/" "~/gfc-cgx/"))
  :config
  ;; I typically use this keymap prefix on macOS
  (define-key projectile-mode-map (kbd "s-p") 'projectile-command-map)
  (global-set-key (kbd "C-c p") 'projectile-command-map)
  (projectile-mode +1))
(provide 'init-projectile)
;;; init-projectile.el ends here
