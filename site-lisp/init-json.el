;;; init-json.el --- 配置 -*- lexical-binding: t -*-
;;; Commentary:
;;; Code:

(use-package json-mode
  :ensure t
  :mode "\\.json\\'"
  :hook ((json-mode . eglot-ensure)
          (json-mode . flymake-mode)))
(with-eval-after-load 'eglot
  (add-to-list 'eglot-server-programs
    '(json-mode . ("vscode-json-language-server" "--stdio"))))

(provide 'init-json)
;;; init-dale.el ends here
