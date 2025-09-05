;;; init-dale.el --- 配置 -*- lexical-binding: t -*-
;;; Commentary:
;;; Code:

(setq current-locale-environment 'zh_CN.UTF-8)
(setq org-timestamp-formats '("%Y-%m-%d" . "%Y-%m-%d %H:%M"))
(setq message-log-max 20000)  ;; 增加消息日志的最大行数
;; 禁用此功能
;; (setq corfu-popupinfo--get-documentation nil)
;; ag需要手动安装
(use-package ag
  :ensure nil)
(use-package company
  :ensure t
  )
;; -------------------------------
;; 配置lisp语言的缩进
;; -------------------------------
(add-hook 'emacs-lisp-mode-hook
  (lambda ()
    (setq-local lisp-indent-offset 2)))
;;snippets模板所需的函数。用于解析def函数中的参数名，类型，默认值
(defun my/python-args-with-types ()
  "从当前 def 函数中提取参数名、类型、默认值."
  (save-excursion
    (python-nav-beginning-of-defun)
    (when (re-search-forward
            "def[[:space:]]+\\w+\\s-*(\\(.*?\\))\\s-*\\(?:->\\s-*\\([^:]+\\)\\)?\\s-*:"
            (line-end-position 5) t)
      (let* ((args-str (match-string 1))
              (return-type (string-trim (or (match-string 2) "Any")))
              (args (split-string args-str "," t "[[:space:]\n]+")))
        (mapcar
          (lambda (arg)
            (if (string-match "\\([a-zA-Z_][a-zA-Z0-9_]*\\)\\s-*:\\s-*\\([^= ]+\\)\\s-*=?\\s-*\\(.*\\)?" arg)
              (list (match-string 1 arg)
                (match-string 2 arg)
                (or (match-string 3 arg) ""))
              (list arg "Any" "")))
          args)))))

(defun fix-python-json ()
  "Replace Python-style JSON with valid JSON."
  (interactive)
  (save-excursion
    (goto-char (point-min))
    (while (re-search-forward "'" nil t)
      (replace-match "\""))
    (goto-char (point-min))
    (while (re-search-forward "\\([ :]\\)Null\\([ ,]\\|$\\)" nil t)
      (replace-match "\\1null\\2"))
    (goto-char (point-min))
    (while (re-search-forward "\\([ :]\\)None\\([ ,]\\|$\\)" nil t)
      (replace-match "\\1null\\2"))
    (goto-char (point-min))
    (while (re-search-forward "\\([ :]\\)True\\([ ,]\\|$\\)" nil t)
      (replace-match "\\1true\\2"))
    (goto-char (point-min))
    (while (re-search-forward "\\([ :]\\)False\\([ ,]\\|$\\)" nil t)
      (replace-match "\\1false\\2"))))

;;
;; (add-hook 'dockerfile-ts-mode-hook
;;   (lambda ()
;;     (setq tab-width 4)
;;     (setq copilot-indentation-offset 4)
;;     (setq copilot-iindent-offset-warning-disable t)
;;     (eglot-mode -1)
;;     (copilot-mode -1)
;; (evil-normal-state)))

(with-eval-after-load 'eglot
  ;; 为 JavaScript 和 TypeScript 配置语言服务器
  (add-to-list 'eglot-server-programs
    '((js-mode js-jsx-mode ts-mode typescript-tsx-mode)
       . ("typescript-language-server" "--stdio")))

  (add-to-list 'eglot-server-programs
    '((web-mode) . ("vls")))

  ;; 为 Vue 配置语言服务器
  (add-to-list 'eglot-server-programs
    '(vue-mode . ("volar-server" "--stdio")))
  ;; 增加sql支持
  ;;(add-to-list 'eglot-server-programs
  ;; '((sql-mode) . ("sqls")))
  )
(add-to-list 'auto-mode-alist '("\\.ts\\'" . typescript-ts-mode))
(add-to-list 'auto-mode-alist '("\\.tsx\\'" . tsx-ts-mode))
;; 自动为支持的模式启用 eglot
(add-hook 'js-ts-mode-hook 'eglot-ensure)
(add-hook 'js-jsx-mode-hook 'eglot-ensure)
(add-hook 'tsx-ts-mode-hook 'eglot-ensure)
(add-hook 'typescript-ts-mode-hook 'eglot-ensure)
(add-hook 'typescript-tsx-mode-hook 'eglot-ensure)
(add-hook 'vue-mode-hook 'eglot-ensure)

;; -------------------------------
;; 此函数会智能判断 buffer 是否有未保存内容，若无修改则静默刷新，避免误操作
;; -------------------------------
(defun refresh-file ()
  "强制刷新当前 buffer 文件."
  (interactive)
  (revert-buffer t (not (buffer-modified-p)) t))
(global-set-key (kbd "C-c C-r") 'refresh-file)  ; 绑定到 C-c C-r


;; -------------------------------
;; 启动后自动全屏
;; -------------------------------
(defun emacs-auto-fullscreen ()
  "Make Emacs fullscreen automatically on startup."
  (interactive)
  (cond
    ((eq system-type 'gnu/linux)
      (toggle-frame-fullscreen))
    ((eq system-type 'darwin)
      (toggle-frame-fullscreen))
    ((eq system-type 'windows-nt)
      (w32-send-sys-command 65488))))

(add-hook 'window-setup-hook 'emacs-auto-fullscreen)


(defvar my/current-project-root nil
  "保存当前文件所属的项目根目录.")

(defvar my/project-changed-hook nil
  "当检测到项目根目录发生变化时调用的 hook."
  )
(defun my/check-project-change ()
  "在打开文件时检测项目是否变更.
如果当前文件所属项目根目录和 my/current-project-root 不同，则更新并运行 my/project-changed-hook。"
  (let* ((proj (if (fboundp 'projectile-project-root)
                 (projectile-project-root)
                 (when-let ((p (project-current)))
                   (project-root p))))
          (new-root (or proj "")))
    (unless (equal new-root my/current-project-root)
      (setq my/current-project-root new-root)
      (run-hooks 'my/project-changed-hook))))

(add-hook 'find-file-hook #'my/check-project-change)


;; -------------------------------
;; 自动加载项目目录下的.env文件
;; -------------------------------
(defun my/load-env-for-current-project ()
  "在切换项目后加载项目根目录下的 .env 文件."
  (message "loading env")
  (when-let ((proj (project-current)))
    (let ((env-file (expand-file-name ".env" (project-root proj))))
      (when (file-exists-p env-file)
        (message "Loading env from %s" env-file)
        (load-env-file env-file)))))

;;(add-hook 'my/project-changed-hook #'my/load-env-for-current-project)

(defun my/load-ejc-conn-for-project ()
  "在项目根目录中查找并加载 `.ejc-conn.el`。"
  (let* ((proj-root (or (and (fboundp 'project-root)
                          (project-root (project-current)))
                      (and (fboundp 'projectile-project-root)
                        (projectile-project-root))))
          (conn-file (when proj-root
                       (expand-file-name ".ejc-conn.el" proj-root))))
    (when (and conn-file (file-exists-p conn-file))
      (load-file conn-file)
      (message "[ejc] Loaded connection from %s" conn-file))))
;;(add-hook 'my/project-changed-hook #'my/load-ejc-conn-for-project)
;;


;; 自动探测项目的根目录。只使用与lsp-mode. 目前使用eglot，所以此处代码无效
;; ---------------------------------
;; (with-eval-after-load 'lsp-mode
;; (setq lsp-auto-guess-root t)  ; 自动检测项目根目录
;; (add-to-list 'lsp-file-watch-ignored-directories "[/\\\\]\\.git\\'")  ; 忽略 .git
;; )

;; ---------------------------------
;;Python docstring 的完整配置
;; ---------------------------------
(yas-global-mode 1)
;; 在 Python 模式下启用 yasnippet
(add-hook 'python-ts-mode-hook #'yas-minor-mode)
(add-hook 'python-mode-hook #'yas-minor-mode)

;; ---------------------------------
;; 自动保存。直接保存到原文件
;; ---------------------------------
(auto-save-visited-mode 1) ; 开启自动保存模式
(setq auto-save-visited-file-name-transforms
  `((".*" ,(expand-file-name "~/.emacs.d/auto-saves/") t)))
(setq auto-save-visited-interval 5) ; 每5秒自动保存一次


;; 其他配置
;;(setq lsp-pyright-venv-path "~/anaconda3/envs")
;;(setq lsp-pyright-use-library-code-for-types t) ;进行类型检查时是否使用库代码来推断类型
;;(setq lsp-pyright-auto-import-completions t)

;;(add-hook 'python-ts-mode-hook #'lsp)
;;(add-hook 'python-mode-hook #'lsp)
;;(add-hook 'html-mode-hook #'lsp)
;;(add-hook 'css-mode-hook #'lsp)

(setq eglot-events-buffer-config
  '((scrollback-size   . 100)   ; 滚动历史记录数
     (truncate-lines    . t)       ; 自动折行
     ))
;;Eglot 使用 LSP 协议中的 textDocument/hover 和 textDocument/signature 功能：
;;hover 用于鼠标/光标悬停时显示文档说明（比如函数签名、类型等）。
;;signature 用于在调用函数时显示参数说明（也就是你说的括号内提示）。
(defun my/eglot-eldoc-strategy ()
  "自定义 Eglot 的 Eldoc 仅展示 hover 信息."
  (let ((eldoc-documentation-strategy #'eldoc-documentation-compose-eagerly))
    (setq-local eldoc-documentation-functions
      (list #'eglot-hover-eldoc-function))))

(add-hook 'eglot-managed-mode-hook #'my/eglot-eldoc-strategy)

(setq grep-program "ag")
(setq grep-command "ag --nogroup --color")
(setq doom-modeline-buffer-file-name-style 'truncate-upto-project)
(evil-mode 1)

(global-set-key (kbd "C-u") 'evil-scroll-up)
(global-set-key (kbd "C-! n") 'flymake-goto-next-error)
(setq enable-local-variables :safe)  ;文件局部变量的处理模式设置为: 仅加载安全变量
(setq eldoc-idle-delay 0.8)  ;; 函数说明稍微延迟显示
(setq comment-style 'multi-line)  ;; 块注释优先

;;-------------------------------
;;在注释当前行（或选中区域）后，自动将光标下移到下一行。
;;-------------------------------
(defun comment-region-or-line-and-move-down ()
  "注释当前行或选区，并将光标移至下一行."
  (interactive)
  (let ((start (if (use-region-p)
                 (region-beginning)
                 (line-beginning-position)))
         (end (if (use-region-p)
                (region-end)
                (line-end-position))))
    (comment-or-uncomment-region start end)
    (forward-line 1)
    (move-beginning-of-line nil)))
;; (global-set-key (kbd "s-/") 'comment-region-or-line)
(global-set-key (kbd "s-/") 'comment-region-or-line-and-move-down)

(use-package undo-fu
  :ensure t)
(with-eval-after-load 'evil
  )

;; 在 org-edit-special 进入代码块后自动启用 Eglot
(defun my/org-src-mode-setup ()
  "Enable language features in org-src edit buffer."
  (when (derived-mode-p 'python-mode)
    ;; 启用 LSP（如 pyright）
    (unless (eglot-current-server)
      (eglot-ensure))

    ;; 启用 Copilot 和 Corfu
    (corfu-mode 1)
    (copilot-mode 1)

    ;; 绑定到 Jupyter REPL（需 emacs-jupyter + ipykernel 已安装）
    ;; (when (fboundp 'jupyter-repl-associate-buffer)
    ;; (ignore-errors (jupyter-repl-associate-buffer)))

    ;; 安全设置补全函数（避免 nil）
    (setq-local completion-at-point-functions
      (delq nil
        (list
          (when (eglot-current-server)
            #'eglot-completion-at-point)
          #'cape-dabbrev #'cape-file)))))

;; 启用上述 hook
(add-hook 'org-src-mode-hook #'my/org-src-mode-setup)
;; 禁用 org buffer 中的 corfu，避免提示混乱
;; (add-hook 'org-mode-hook (lambda () (corfu-mode -1)))

;; (use-package reformatter
;; :ensure t)

;; (reformatter-define black-format
;; :program "black"
;; :args '("-"))

;; (add-hook 'python-mode-hook #'black-format-on-save-mode)

(add-hook 'org-src-mode-hook
  (lambda ()
    (when (derived-mode-p 'python-mode)
      (black-format-on-save-mode))))
(add-hook 'org-edit-src-exit-hook
  (lambda ()
    (when (derived-mode-p 'python-mode)
      (black-format-buffer))
    (when (derived-mode-p 'js-mode 'typescript-mode)
      (prettier-format-buffer))))

(use-package jupyter
  :ensure t
  )

(with-eval-after-load 'org
  (let ((langs '((jupyter . t))))  ;; 你要追加的语言
    (dolist (lang langs)
      (add-to-list 'org-babel-load-languages lang))
    (org-babel-do-load-languages 'org-babel-load-languages org-babel-load-languages)))

(defun my/org-src-maybe-disable-corfu ()
  (when (member org-src-lang-mode '("jupyter-python" "python" "ipython"))
    (corfu-mode -1)))
;;(add-hook 'org-src-mode-hook #'my/org-src-maybe-disable-corfu)

;; (use-package ox-pandoc
;;   :ensure t
;;   :after "org"
;;   :config (require 'ox-pandoc))
;; (require 'ox-pandoc)

(setq org-export-babel-evaluate nil)  ;; 禁止导出时执行代码块
;; 执行时禁用自动保存
(add-hook 'org-babel-pre-execute-hook
  (lambda ()
    (setq save-some-buffers-function #'ignore)))

(add-hook 'org-babel-post-execute-hook
  (lambda ()
    (setq save-some-buffers-function #'save-some-buffers)))

;; 设置mini buffer显示时间
(display-time-mode 1)

(defun evil-visual-add-quotes ()
  "在 Evil visual 模式中给选中区域添加双引号."
  (interactive)
  (when (use-region-p)
    (let ((beg (region-beginning))
           (end (region-end)))
      (save-excursion
        (goto-char end)
        (insert "\"")
        (goto-char beg)
        (insert "\"")))))
;; 绑定到 " 键（仅在 visual 模式下）
(define-key evil-visual-state-map (kbd "\"") #'evil-visual-add-quotes)


;; 加载豆包补全包
;; (require 'doubao-copilot)

;; 配置豆包 API（替换为你的实际 API 信息）
;; (setq doubao-copilot-api-key (getenv "DOUBAO_API_KEY"))
;; (setq doubao-copilot-model "doubao-1-5-pro-32k-250115")

(add-hook 'git-commit-setup-hook 'copilot-chat-insert-commit-message)

(provide 'init-dale)
;;; init-dale.el ends here
