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


;; Sphinx/Google 风格
(use-package sphinx-doc
  :ensure t
  :commands (sphinx-doc sphinx-doc-mode)
  :hook ((python-mode python-ts-mode) .   ; 同时对两种模式生效
         (lambda ()
           (require 'sphinx-doc)           ; 确保加载
           (sphinx-doc-mode 1)))         ; 启用 minor mode
  :init
  ;; Google 风格：Args/Returns 段落
  (setq sphinx-doc-style 'google))

(defun my/python-auto-docstring-trigger ()
  "在 Python 模式下，输入三个双引号后自动生成 docstring。"
  (when (and (memq major-mode '(python-mode python-ts-mode))
             ;; 刚插入的三个字符是 """
             (>= (point) 3)
             (string= (buffer-substring-no-properties
                       (- (point) 3) (point))
                      "\"\"\""))
    ;; 删除刚输入的三引号
    (delete-char -3)
    ;; 插入并生成 docstring（按需切换下面一行）
    ;; Google 风格
    ;;(sphinx-doc)
    ;;(sphinx-doc--insert-docstring 'google)
    ;; NumPy 风格（numpydoc）
    ;; (numpydoc-generate)
    ;; Python 插入器
    (python-insert-docstring)
    ))

;;(add-hook 'post-self-insert-hook #'my/python-auto-docstring-trigger)
;; 让 sphinx-doc 自动填入类型提示和默认值
(setq sphinx-doc-include-types t)        ; t 表示同时插入 :type: 和默认值

;; 可选：控制 docstring 插入位置（默认 'after'）
(setq sphinx-doc-location 'after)        ; 在 def 下一行插入

;; 可选：去掉 author 字段
(setq sphinx-doc-author nil)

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
