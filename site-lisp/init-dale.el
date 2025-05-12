;;; init-dale.el --- 配置 -*- lexical-binding: t -*-
;;; Commentary:
;;; Code:

(setq current-locale-environment 'zh_CN.UTF-8)
;; -------------------------------
;; 配置lisp语言的缩进
;; -------------------------------
(add-hook 'emacs-lisp-mode-hook
  (lambda ()
    (setq-local lisp-indent-offset 2)))

;;snippets模板所需的函数。用于解析def函数中的参数名，类型，默认值
(defun my/python-args-with-types ()
  "从当前 def 函数中提取参数名、类型、默认值。"
  (save-excursion
    (python-nav-beginning-of-defun)
    (when (re-search-forward
            "def[[:space:]]+\\w+\\s-*(\\(.*?\\))\\s-*->\\s-*\\([^:]+\\)?:"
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


;; -------------------------------
;; 配置 SQL 模式的缩进
;; -------------------------------
;; (add-hook 'sql-mode-hook
;; (lambda ()
;; (setq tab-width 4)        ; 制表符宽度
;; (setq sql-indent-offset 4) ; 原生 SQL 缩进
;; (setq copilot-indentation-offset 4) ; Copilot 专用缩进
;; (setq copilot-indent-offset-warning-disable t) ;copilot不支持sql，这里屏蔽缩进的告警信息
;; (eglot-ensure)
;; (evil-normal-state)
;; (add-to-list eglot-server-programs
;; '((sql-mode . ("sqls"))))
;; ))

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

  ;; 为 Vue 配置语言服务器
  (add-to-list 'eglot-server-programs
    '(vue-mode . ("volar-server" "--stdio")))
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
;;


;; -------------------------------
;; 将 shell 环境中的 PATH 变量的值应用到 Emacs 的 exec-path 变量中。
;; -------------------------------
(when (memq window-system '(mac ns x))
  (exec-path-from-shell-initialize))

(defvar my/current-project-root nil
  "保存当前文件所属的项目根目录.")

(defvar my/project-changed-hook nil
  "当检测到项目根目录发生变化时调用的 hook。"
  )
(defun my/check-project-change ()
  "在打开文件时检测项目是否变更。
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
(defconst env-line-regexp
  "^\\(?:\\(?:export\\|exprot\\)[ \t]+\\)?\\([A-Za-z0-9_]+\\)=\\(.*?\\)\\(?:;[ \t]*export[ \t]+\\1;\\)?$"
  "匹配环境变量配置的正则表达式。
支持以下格式：
1. KEY=VALUE
2. KEY=VALUE; export KEY;
3. export KEY=VALUE
4. exprot KEY=VALUE
其中，KEY 只包含字母、数字和下划线，VALUE 为非贪婪匹配的任意字符。")

(defun load-env-file (file-path)
  "加载严格格式的 .env 文件，忽略无效行和注释行."
  (message "加载env")
  (when (file-exists-p file-path)
    (with-temp-buffer
      (insert-file-contents file-path)
      (goto-char (point-min))
      (while (not (eobp))
        (let ((line (string-trim (buffer-substring (line-beginning-position) (line-end-position)))))
          (cond
            ((or (string-empty-p line)
               (string-prefix-p "#" line)) ; 忽略空行和注释行
              nil)
            ((string-match env-line-regexp line) ; 有效行
              (let ((var (match-string 1 line))
                     (value (match-string 2 line)))
                (setenv var value)))
            (t ; 非空无效行
              (message "[WARN] 无效 .env 行: %s" line))))
        (forward-line 1)))))
(defun my/load-env-for-current-project ()
  "在切换项目后加载项目根目录下的 .env 文件。"
  (message "loading env")
  (when-let ((proj (project-current)))
    (let ((env-file (expand-file-name ".env" (project-root proj))))
      (when (file-exists-p env-file)
        (message "Loading env from %s" env-file)
        (load-env-file env-file)))))

(add-hook 'my/project-changed-hook #'my/load-env-for-current-project)
;;(add-hook 'projectile-after-switch-project-hook #'my/load-env-for-current-project)
;;

;; 加载 SSH agent 环境变量
(defun load-ssh-agent-env ()
  "加载当前主机的 SSH agent 环境变量文件."
  (let* ((computer-name (string-trim (shell-command-to-string "scutil --get ComputerName")))
          (ssh-env-file (format "/Users/dale/.ssh/environment-%s" computer-name)))
    (when (file-exists-p ssh-env-file)
      (load-env-file ssh-env-file))))(load-ssh-agent-env)

;; ---------------------------------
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

;; 定义 Python docstring 模板
(defun my-python-yasnippets ()
  (let ((snippet-dir (expand-file-name "snippets" user-emacs-directory)))
    (when (file-directory-p snippet-dir)
      (add-to-list 'yas-snippet-dirs snippet-dir)
      (yas-load-directory snippet-dir))))

;;(my-python-yasnippets)

;;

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

(with-eval-after-load 'evil
  (define-key evil-normal-state-map (kbd "M-<left>") 'move-beginning-of-line)
  (define-key evil-normal-state-map (kbd "M-<right>") 'move-end-of-line)
  (define-key evil-insert-state-map (kbd "M-<left>") 'move-beginning-of-line)
  (define-key evil-insert-state-map (kbd "M-<right>") 'move-end-of-line)
  (define-key evil-emacs-state-map  (kbd "M-<left>") 'move-beginning-of-line)
  (define-key evil-emacs-state-map  (kbd "M-<right>") 'move-end-of-line))



(provide 'init-dale)
;;; init-dale.el ends here
