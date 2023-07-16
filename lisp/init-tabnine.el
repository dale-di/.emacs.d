
(require 'init-funcs)

;; tabnine mode
(use-package company-tabnine
             :ensure t
             :init
             (add-to-list 'company-backends #'company-tabnine)
             (setq company-idle-delay 0)
            (setq company-show-numbers t))

(provide 'init-tabnine)
