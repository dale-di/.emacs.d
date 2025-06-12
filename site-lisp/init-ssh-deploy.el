;;; init-ssh-deploy.el --- 配置 -*- lexical-binding: t -*-
;;; Commentary:
;;; Code:

(use-package ssh-deploy
  :ensure t
  :demand
  :after hydra
  :hook ((after-save . ssh-deploy-after-save)
                                        ;(find-file . ssh-deploy-find-file)
          )
  :config
  ;;(ssh-deploy-line-mode) ;; If you want mode-line feature
  (ssh-deploy-add-menu) ;; If you want menu-bar feature
  (ssh-deploy-hydra "C-c C-y") ;; If you want the hydra feature
  (setq ssh-deploy-exclude-list
    '("\\\.git/" ".DS_Store" "\\\.dir-locals\\\.el" "\\\.org"))
  (setq ssh-deploy-debug 0)
  (setq ssh-deploy-root-local "/Users/dale/codes/dudujia/")
  (setq ssh-deploy-root-remote "/ssh:dale@dudujia:/home/dale/codes/dudujia/")
  (setq ssh-deploy-async 1)
  (setq ssh-deploy-force-on-explicit-save 1)
  )
(with-eval-after-load 'tramp-sh
  ;; 指定远程使用 /bin/bash，并用 -c 执行命令
  (setq tramp-remote-shell "/bin/bash"
    tramp-remote-shell-args '("-l" "-c")))
(provide 'init-ssh-deploy)
;;; init-ssh-deploy.el ends here
