;; 配置 conda.el
(use-package conda
  :ensure t
  :init
  (conda-env-autoactivate-mode t)
  :config
  ;; if you want interactive shell support, include:
  (conda-env-initialize-interactive-shells)
  ;; if you want eshell support, include:
  (conda-env-initialize-eshell)
  (setq conda-env-home-directory (expand-file-name "~/anaconda3"))
  (setq
    conda-anaconda-home (expand-file-name "~/anaconda3"))
  ;; if you want to automatically activate a conda environment on the opening of a file:
  (add-hook 'find-file-hook (lambda () (when (bound-and-true-p conda-project-env-path)
                                          (conda-env-activate-for-buffer)))))
(use-package python-docstring
             :ensure t
             )
;; -------------------------------
;; flymake-pyright 配置：使用 pyright 作为 flymake 后端
;; -------------------------------
;;(require 'flymake-pyright)
;;(add-hook 'python-mode-hook #'flymake-pyright-setup-backend)

;; ag需要手动安装
(use-package ag
  :ensure nil)
;
(use-package projectile
  :ensure t
  :init
  (setq projectile-project-search-path '("~/codes/" "~/gfc-cgx/"))
  :config
  ;; I typically use this keymap prefix on macOS
  (define-key projectile-mode-map (kbd "s-p") 'projectile-command-map)
  (global-set-key (kbd "C-c p") 'projectile-command-map)
  (projectile-mode +1))

(provide 'init-conda)
