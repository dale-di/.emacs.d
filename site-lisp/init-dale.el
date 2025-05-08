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
;; 使用black做格式化
;; -------------------------------
(defun my-python-format-with-black ()
  "使用 Black 格式化当前 Python 缓冲区内容，同时尽量保持光标和窗口显示的位置（采用行偏移恢复）。"
  (interactive)
  (when (and buffer-file-name (executable-find "black"))
    ;; 保存当前光标位置、窗口起始位置以及相对行偏移
    (let* ((orig-point (point))
            (orig-window-start (window-start))
            (line-offset (- (line-number-at-pos orig-point)
                           (line-number-at-pos orig-window-start)))
            (buf (get-buffer-create "*black*"))
            (err-buf (get-buffer-create "*black-errors*"))
            exit-code formatted-code)
      (message "开始格式化: %s %s" orig-point orig-window-start)
      ;; 清空临时 buffer，并调用 black 将输出保存到 buf 中
      (with-current-buffer buf (erase-buffer))
      (setq exit-code
        (call-process-region (point-min) (point-max)
          "black"
          nil                     ;; 不删除输入区域
          (list buf nil err-buf)  ;; stdout 到 buf, stderr 到 err-buf
          nil                     ;; 不显示过程输出
          "-q" "-"))             ;; quiet 模式及读取当前 buffer 内容
      (setq formatted-code (with-current-buffer buf (buffer-string)))
      (if (zerop exit-code)
        (progn
          ;; 替换当前 buffer 内容
          (with-silent-modifications
            (erase-buffer)
            (insert formatted-code))
          ;; 恢复光标和窗口位置
          (goto-char orig-point)
          ;; 从新 buffer 开始向下移动 line-offset 行，并设为窗口起始点
          (save-excursion
            (goto-char (point-min))
            (forward-line line-offset)
            (set-window-start (selected-window) (point) t))
          ;; 刷新语法高亮和重绘
          (if (fboundp 'font-lock-flush)
            (font-lock-flush)
            (with-no-warnings (jit-lock-fontify-buffer)))
          (redisplay t)
          (message "Black 格式化成功"))
        (message "Black 格式化失败，请查看 *black-errors*")))))

(defun my-enable-python-black-formatting ()
  "为 Python 文件在保存前添加 Black 格式化函数。"
  (setq python-indent-offset 4)
  ;;(remove-hook 'before-save-hook #'lsp-format-buffer t)
  ;;(remove-hook 'after-save-hook #'lsp-pyright-format-buffer)
  ;;(remove-hook 'before-save-hook #'delete-trailing-whitespace t)
  ;; 解决报错Disabling backend flymake-proc-legacy-flymake because (error Can’t find a suitable init function)
  (remove-hook 'flymake-diagnostic-functions 'flymake-proc-legacy-flymake)
  (apheleia-mode +1)
  ;;(add-hook 'before-save-hook 'my-python-format-with-black)
  )

;; 仅在 Python mode 下启用
(add-hook 'python-ts-mode-hook 'my-enable-python-black-formatting t)
(add-hook 'python-mode-hook 'my-enable-python-black-formatting t)


(use-package apheleia
  :ensure t
  :init
  (require 'apheleia-formatters)
  :config
  ;; 指定 Black 作为 python-mode 的格式化工具
  ;;(set-formatter! 'black '("black" "-q" "-") :modes '(python-mode))
  (setf (alist-get 'black apheleia-formatters)
    '("black" "-q" "-"))
  (setf (alist-get 'python-mode apheleia-mode-alist)
    '(black))
  (setf (alist-get 'python-ts-mode apheleia-mode-alist)
    '(black))
  (apheleia-global-mode +1))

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
  "加载严格格式的 .env 文件，忽略无效行."
  (message "加载env")
  (when (file-exists-p file-path)
    (with-temp-buffer
      (insert-file-contents file-path)
      (goto-char (point-min))
      (while (not (eobp))
        (let ((line (string-trim (buffer-substring (line-beginning-position) (line-end-position)))))
          (cond
            ((string-match env-line-regexp line) ; 有效行
              (let ((var (match-string 1 line))
                     (value (match-string 2 line)))
                (setenv var value)))
            ((not (string-empty-p line)) ; 非空无效行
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
  (let ((ssh-env-file "/Users/dale/.ssh/environment-dale-Mac-mini"))
    (when (file-exists-p ssh-env-file) (load-env-file ssh-env-file))
    )
  )
(load-ssh-agent-env)

;; ---------------------------------
;; 自动探测项目的根目录。只使用与lsp-mode
;; ---------------------------------
(with-eval-after-load 'lsp-mode
  (setq lsp-auto-guess-root t)  ; 自动检测项目根目录
  (add-to-list 'lsp-file-watch-ignored-directories "[/\\\\]\\.git\\'")  ; 忽略 .git
  )

;; ---------------------------------
;; 定义两个函数用于切换到下一个或上一个 buffer
;; ---------------------------------
(defgroup my-buffer-utils nil
  "按正则过滤 buffer 的自定义设置."
  :group 'convenience)

(defcustom my/excluded-buffer-name-regexps
  '("^\\*.*\\*$" "^magit.*" "\\.log$")
  "一个正则列表，匹配到的 buffer-name 将被 `f-normal-buffer` 排除掉."
  :type '(repeat regexp)
  :group 'my-buffer-utils)

(require 'seq)  ;; 确保 seq-some 可用

(defun f-normal-buffer ()
  "过滤“正常” buffer：既非只读、又有文件关联、且名称不匹配 `my/excluded-buffer-name-regexps` 中任意正则。"
  (and
    ;; 不是只读
    (not buffer-read-only)
    ;; 关联了文件
    (buffer-file-name)
    ;; 名称不在排除列表内
    (not
      (seq-some
        (lambda (re)
          (string-match-p re (buffer-name)))   ; 检测名字符串是否匹配正则 :contentReference[oaicite:0]{index=0}
        my/excluded-buffer-name-regexps))))    ; seq-some 返回第一个非 nil 值，否则 nil :conte
(defun c-switch-to-next-buffer ()
  "下一个buffer."
  (interactive)
  (unless (minibufferp)
    (let ((p t) (bn (buffer-name)))
      (switch-to-next-buffer)
      (while (and p (not (f-normal-buffer)))
        (switch-to-next-buffer)
        (when (string= bn (buffer-name)) (setq p nil))))))

(defun c-switch-to-prev-buffer ()
  "上一个buffer."
  (interactive)
  (unless (minibufferp)
    (let ((p t) (bn (buffer-name)))
      (switch-to-prev-buffer)
      (while (and p (not (f-normal-buffer)))
        (switch-to-prev-buffer)
        (when (string= bn (buffer-name)) (setq nil p))))))
(defun comment-region-or-line ()
  "Comments or uncomments the region or the current line if there's no active region."
  (interactive)
  (if (region-active-p)
    (comment-or-uncomment-region (region-beginning) (region-end))
    (comment-or-uncomment-region (line-beginning-position) (line-end-position))))
(global-set-key (kbd "s-M-[") 'c-switch-to-prev-buffer)
(global-set-key (kbd "s-M-]") 'c-switch-to-next-buffer)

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
  '((scrollback-size   . 10000)   ; 滚动历史记录数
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

;; -------------------------------
;; 配置Copilot作为自动补全工具
;; -------------------------------
(use-package copilot
  :ensure t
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

(defun my/python-indent-after-completion ()
  (when (eq major-mode 'python-mode)
    (indent-according-to-mode)))

(add-hook 'company-completion-finished-hook #'my/python-indent-after-completion)
;;(add-hook 'python-ts-mode-hook (lambda () (electric-pair-mode -1)))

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


  (provide 'init-dale)
;;; init-dale.el ends here
