
(require 'init-funcs)

;; evil mode
(use-package evil
  :ensure t
  :init (evil-mode 1)
  ;; treemacs使用emacs模式，而不是evil
  (evil-set-initial-state 'treemacs-mode 'emacs))

(provide 'init-evil)
