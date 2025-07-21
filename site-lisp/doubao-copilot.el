;;; doubao-copilot.el --- 豆包大模型自动补全工具 -*- lexical-binding: t; -*-

;; Copyright (C) 2025

;; Author: Assistant
;; Keywords: completion, ai, doubao
;; Version: 1.0.0
;; Package-Requires: ((emacs "30.1") (corfu "1.5") (eglot "1.17") (request "0.3.3") (json "1.5"))

;;; Commentary:
;; 这是一个模仿 GitHub Copilot 的豆包大模型自动补全工具
;; 支持多种编程语言，提供智能代码补全功能

;;; Code:

(require 'json)          ;; JSON 处理库
(require 'request)       ;; HTTP 请求库
(require 'corfu)         ;; 补全框架
(require 'eglot)         ;; LSP 客户端
(require 'cl-lib)        ;; Common Lisp 扩展
(require 'seq)           ;; 序列处理函数

;;; 自定义组和变量定义

(defgroup doubao-copilot nil
  "豆包大模型自动补全工具配置组"
  :group 'completion
  :prefix "doubao-copilot-")

(defcustom doubao-copilot-api-key ""
  "豆包大模型的 API 密钥"
  :type 'string
  :group 'doubao-copilot)

(defcustom doubao-copilot-api-url "https://ark.cn-beijing.volces.com/api/v3/chat/completions"
  "豆包大模型的 API 端点 URL"
  :type 'string
  :group 'doubao-copilot)

(defcustom doubao-copilot-model "doubao-pro-32k"
  "使用的豆包大模型版本"
  :type 'string
  :group 'doubao-copilot)

(defcustom doubao-copilot-max-tokens 2048
  "生成补全内容的最大 token 数量"
  :type 'integer
  :group 'doubao-copilot)

(defcustom doubao-copilot-temperature 0.2
  "大模型生成的温度参数，控制随机性"
  :type 'float
  :group 'doubao-copilot)

(defcustom doubao-copilot-context-lines-before 50
  "包含在上下文中的光标前行数"
  :type 'integer
  :group 'doubao-copilot)

(defcustom doubao-copilot-context-lines-after 20
  "包含在上下文中的光标后行数"
  :type 'integer
  :group 'doubao-copilot)

(defcustom doubao-copilot-enable-file-context t
  "是否启用文件级上下文分析"
  :type 'boolean
  :group 'doubao-copilot)

(defcustom doubao-copilot-enable-project-context t
  "是否启用项目级上下文分析"
  :type 'boolean
  :group 'doubao-copilot)

(defcustom doubao-copilot-enable-lsp-integration t
  "是否启用 LSP 语义信息集成"
  :type 'boolean
  :group 'doubao-copilot)

(defcustom doubao-copilot-supported-languages
  '("python" "go" "javascript" "vue" "typescript" "java" "c" "cpp" "rust")
  "支持的编程语言列表"
  :type '(repeat string)
  :group 'doubao-copilot)

(defcustom doubao-copilot-auto-trigger-delay 0.5
  "自动触发补全的延迟时间（秒）"
  :type 'float
  :group 'doubao-copilot)

(defcustom doubao-copilot-enable-inline-preview t
  "是否启用行内预览功能（ghost text）"
  :type 'boolean
  :group 'doubao-copilot)

(defcustom doubao-copilot-debug nil
  "If non-nil, Doubao Copilot will print debug messages."
  :type 'boolean
  :group 'doubao-copilot)

;;; 全局变量

(defvar doubao-copilot--completion-cache (make-hash-table :test 'equal)
  "补全结果缓存哈希表")

(defvar doubao-copilot--current-request nil
  "当前正在进行的异步请求对象")

(defvar doubao-copilot--inline-overlay nil
  "用于显示 inline ghost text 的 overlay 对象")

(defvar doubao-copilot--last-completion-point nil
  "上次补全的位置点")

(defvar doubao-copilot--completion-timer nil
  "补全触发定时器")

;;; 补全提示词模板配置

(defvar doubao-copilot-system-prompt
  "你是一个专业的代码补全助手，类似于 GitHub Copilot。请根据提供的代码上下文生成合适的补全建议。

规则：
1. 只返回需要补全的代码部分，不要包含解释性文字
2. 保持代码风格与现有代码一致
3. 考虑变量作用域和函数签名
4. 生成的代码应该符合语言规范和最佳实践
5. 如果是注释补全，生成相应的注释内容
6. 如果上下文不足以生成有意义的补全，返回空字符串"
  "系统提示词，定义AI助手的角色和行为规范")

(defvar doubao-copilot-user-prompt-template
  "请为以下代码位置生成补全：

文件类型：%s
补全类型：%s

代码上下文：
```%s
%s
```

光标位置：[CURSOR]

%s%s

请生成从光标位置开始的代码补全，只返回需要补全的代码部分。"
  "用户提示词模板，包含占位符用于动态填充内容")

;;; 语言特定配置

(defvar doubao-copilot-language-configs
  '(("python" . (:comment-prefix "#" :indent-size 4 :file-extensions (".py")))
     ("javascript" . (:comment-prefix "//" :indent-size 2 :file-extensions (".js" ".jsx")))
     ("typescript" . (:comment-prefix "//" :indent-size 2 :file-extensions (".ts" ".tsx")))
     ("vue" . (:comment-prefix "//" :indent-size 2 :file-extensions (".vue")))
     ("go" . (:comment-prefix "//" :indent-size 8 :file-extensions (".go")))
     ("java" . (:comment-prefix "//" :indent-size 4 :file-extensions (".java")))
     ("c" . (:comment-prefix "//" :indent-size 4 :file-extensions (".c" ".h")))
     ("cpp" . (:comment-prefix "//" :indent-size 4 :file-extensions (".cpp" ".hpp" ".cc")))
     ("rust" . (:comment-prefix "//" :indent-size 4 :file-extensions (".rs"))))
  "不同编程语言的特定配置信息")

(defun doubao-copilot-debug-message (format-string &rest args)
  "Print debug message if `doubao-copilot-debug' is non-nil."
  (when doubao-copilot-debug
    (apply #'message (concat "[DoubaoCopilot DEBUG] " format-string) args)))

;;; 补全类型检测函数

(defun doubao-copilot--detect-completion-type ()
  "检测当前位置需要的补全类型"
  (save-excursion
    (let ((line (buffer-substring-no-properties (line-beginning-position) (point))) ;; 获取当前行内容
           (prev-char (char-before))) ;; 获取光标前一个字符
      (cond
        ;; 检测注释补全
        ((string-match-p "^[ \t]*#\\|^[ \t]*//" line) 'comment)
        ;; 检测函数定义补全
        ((string-match-p "def\\s-+\\|function\\s-+\\|func\\s-+" line) 'function)
        ;; 检测类定义补全
        ((string-match-p "class\\s-+" line) 'class)
        ;; 检测导入语句补全
        ((string-match-p "import\\s-+\\|from\\s-+" line) 'import)
        ;; 检测方法调用补全（前面有点号）
        ((eq prev-char ?.) 'method)
        ;; 检测变量声明补全
        ((string-match-p "let\\s-+\\|const\\s-+\\|var\\s-+" line) 'variable)
        ;; 默认为表达式补全
        (t 'expression)))))

;;; 上下文收集函数

(defun doubao-copilot--get-editor-context ()
  "获取编辑器当前上下文信息"
  (let* ((current-point (point)) ;; 当前光标位置
          (start-line (max 1 (- (line-number-at-pos) doubao-copilot-context-lines-before))) ;; 计算开始行号
          (end-line (min (line-number-at-pos (point-max)) ;; 计算结束行号
                      (+ (line-number-at-pos) doubao-copilot-context-lines-after)))
          (start-pos (save-excursion (goto-line start-line) (point))) ;; 转换为位置
          (end-pos (save-excursion (goto-line end-line) (line-end-position)))) ;; 转换为位置
    ;; 返回上下文信息
    (list :before (buffer-substring-no-properties start-pos current-point)
      :after (buffer-substring-no-properties current-point end-pos)
      :current-line (buffer-substring-no-properties (line-beginning-position) (line-end-position))
      :line-number (line-number-at-pos)
      :column (current-column))))

(defun doubao-copilot--get-file-context ()
  "获取文件级上下文信息"
  (when doubao-copilot-enable-file-context
    (let ((file-size (buffer-size)) ;; 获取文件大小
           (max-context-size 8192)) ;; 设置最大上下文大小
      (if (< file-size max-context-size)
        ;; 如果文件小于限制，返回全部内容
        (buffer-substring-no-properties (point-min) (point-max))
        ;; 否则返回文件开头的部分内容
        (buffer-substring-no-properties (point-min) (min (point-max) max-context-size))))))

(defun doubao-copilot--get-project-context ()
  "获取项目级上下文信息（如package.json、requirements.txt等）"
  (when doubao-copilot-enable-project-context
    (let ((project-root (or (locate-dominating-file default-directory ".git") ;; 查找项目根目录
                          (locate-dominating-file default-directory "package.json")
                          (locate-dominating-file default-directory "requirements.txt")
                          (locate-dominating-file default-directory "go.mod")
                          default-directory))
           (context-files '("package.json" "requirements.txt" "go.mod" "Cargo.toml")) ;; 项目配置文件列表
           (project-context ""))
      ;; 遍历配置文件并收集内容
      (dolist (file context-files)
        (let ((file-path (concat project-root file)))
          (when (file-exists-p file-path)
            (setq project-context
              (concat project-context
                (format "\n--- %s ---\n" file)
                (with-temp-buffer
                  (insert-file-contents file-path)
                  (buffer-substring-no-properties (point-min)
                    (min (point-max) 2048))))))))
      project-context)))

;;; LSP 集成函数

(defun doubao-copilot--get-lsp-context ()
  "获取 LSP 语义信息"
  (when (and doubao-copilot-enable-lsp-integration (eglot-managed-p)) ;; 检查是否启用LSP且当前缓冲区被eglot管理
    (condition-case err
      (let* ((symbols (eglot--request (eglot--current-server-or-lose) ;; 请求文档符号
                        :textDocument/documentSymbol
                        (list :textDocument (eglot--TextDocumentIdentifier))))
              (hover-info (eglot--request (eglot--current-server-or-lose) ;; 请求悬停信息
                            :textDocument/hover
                            (list :textDocument (eglot--TextDocumentIdentifier)
                              :position (eglot--pos-to-lsp-position))))
              (context-info ""))
        ;; 处理符号信息
        (when symbols
          (setq context-info (concat context-info "\n--- 符号信息 ---\n"
                               (mapconcat (lambda (sym)
                                            (format "%s: %s"
                                              (plist-get sym :name)
                                              (plist-get sym :kind)))
                                 symbols "\n"))))
        ;; 处理悬停信息
        (when hover-info
          (let ((contents (plist-get hover-info :contents)))
            (when contents
              (setq context-info (concat context-info "\n--- 悬停信息 ---\n"
                                   (if (stringp contents) contents
                                     (plist-get contents :value)))))))
        context-info)
      (error ;; 错误处理
        (message "获取 LSP 上下文时出错: %s" (error-message-string err))
        ""))))

;;; Token 控制函数

(defun doubao-copilot--estimate-tokens (text)
  "估算文本的 token 数量（简单估算：每4个字符约等于1个token）"
  (/ (length text) 4))

(defun doubao-copilot--truncate-context (context max-tokens)
  "截断上下文以符合 token 限制"
  (let ((estimated-tokens (doubao-copilot--estimate-tokens context)))
    (if (<= estimated-tokens max-tokens)
      context ;; 如果token数量在限制内，直接返回
      ;; 否则按比例截断
      (let ((ratio (/ (float max-tokens) estimated-tokens)))
        (substring context 0 (floor (* (length context) ratio)))))))

;;; 语言检测函数

(defun doubao-copilot--get-current-language ()
  "获取当前缓冲区的编程语言"
  (let* ((mode-name (symbol-name major-mode)) ;; 获取主模式名称
          (file-name (or (buffer-file-name) "")) ;; 获取文件名
          (file-ext (file-name-extension file-name))) ;; 获取文件扩展名
    (cond
      ;; 根据主模式判断语言
      ((string-match "python" mode-name) "python")
      ((string-match "javascript" mode-name) "javascript")
      ((string-match "typescript" mode-name) "typescript")
      ((string-match "vue" mode-name) "vue")
      ((string-match "go" mode-name) "go")
      ((string-match "java" mode-name) "java")
      ((string-match "c-mode" mode-name) "c")
      ((string-match "c\\+\\+" mode-name) "cpp")
      ((string-match "rust" mode-name) "rust")
      ;; 根据文件扩展名判断语言
      ((string= file-ext "py") "python")
      ((member file-ext '("js" "jsx")) "javascript")
      ((member file-ext '("ts" "tsx")) "typescript")
      ((string= file-ext "vue") "vue")
      ((string= file-ext "go") "go")
      ((string= file-ext "java") "java")
      ((member file-ext '("c" "h")) "c")
      ((member file-ext '("cpp" "hpp" "cc")) "cpp")
      ((string= file-ext "rs") "rust")
      ;; 默认为通用语言
      (t "text"))))

;;; 补全候选排序函数

;; (defun doubao-copilot--score-completion (completion context)
;;   "为补全候选项计算分数，用于排序"
;;   (let ((score 0) ;; 初始分数
;;          (completion-lower (downcase completion)) ;; 转换为小写用于比较
;;          (context-lower (downcase context))) ;; 转换为小写用于比较

;;     ;; 长度分数（较短的补全通常更相关）
;;     (setq score (+ score (/ 100.0 (+ (length completion) 1))))

;;     ;; 上下文匹配分数
;;     (when (string-match-p (regexp-quote completion-lower) context-lower)
;;       (setq score (+ score 50)))

;;     ;; 语法完整性分数（检查是否包含常见的语法元素）
;;     (when (string-match-p "[(){};]" completion)
;;       (setq score (+ score 20)))

;;     ;; 返回最终分数
;;     score))

;; (defun doubao-copilot--sort-completions (completions context)
;;   "对补全候选项进行智能排序"
;;   (sort completions ;; 使用排序函数
;;     (lambda (a b)
;;       (> (doubao-copilot--score-completion a context) ;; 比较分数
;;         (doubao-copilot--score-completion b context)))))

                                        ; API 请求函数

(defun doubao-copilot--build-request-payload (context completion-type language)
  "构建发送给豆包大模型的请求载荷"
  (let* ((editor-ctx (plist-get context :editor)) ;; 获取编辑器上下文
          (file-ctx (plist-get context :file)) ;; 获取文件上下文
          (project-ctx (plist-get context :project)) ;; 获取项目上下文
          (lsp-ctx (plist-get context :lsp)) ;; 获取LSP上下文
          (before-cursor (plist-get editor-ctx :before)) ;; 光标前内容
          (after-cursor (plist-get editor-ctx :after)) ;; 光标后内容
          (full-context (concat before-cursor "[CURSOR]" after-cursor)) ;; 完整上下文
          ;; 构建额外上下文信息
          (additional-context (concat
                                (if file-ctx (concat "\n--- 文件上下文 ---\n" file-ctx) "")
                                (if project-ctx (concat "\n--- 项目上下文 ---\n" project-ctx) "")
                                (if lsp-ctx (concat "\n--- LSP 语义信息 ---\n" lsp-ctx) "")))
          ;; 使用提示词模板生成最终提示
          (user-prompt (format doubao-copilot-user-prompt-template
                         language
                         (symbol-name completion-type)
                         language
                         full-context
                         additional-context
                         "")))

    ;; 构建 JSON 请求载荷
    `((model . ,doubao-copilot-model)
       (messages . [((role . "system") (content . ,doubao-copilot-system-prompt))
                     ((role . "user") (content . ,(doubao-copilot--truncate-context
                                                    user-prompt
                                                    (- doubao-copilot-max-tokens 500))))])
       (max_tokens . ,doubao-copilot-max-tokens)
       (temperature . ,doubao-copilot-temperature)
       (stream . ,json-false))))

(defun doubao-copilot--send-request (payload callback)
  "发送异步请求到豆包大模型API"
  ;; 取消之前的请求
  (doubao-copilot-debug-message "URL: %s" doubao-copilot-api-url)
  (doubao-copilot-debug-message "api-key: %s" doubao-copilot-api-key)
  (when doubao-copilot--current-request
    (request-abort doubao-copilot--current-request))

  ;; 发送新请求
  (setq doubao-copilot--current-request
    (request doubao-copilot-api-url
      :type "POST" ;; POST请求
      :headers `(("Content-Type" . "application/json") ;; 设置内容类型
                  ("Authorization" . ,(concat "Bearer " doubao-copilot-api-key))) ;; 认证头
      :data (json-encode payload) ;; JSON编码载荷
      :parser 'json-read ;; JSON解析器
      :success (cl-function ;; 成功回调
                 (lambda (&key data &allow-other-keys)
                   (setq doubao-copilot--current-request nil) ;; 清空当前请求
                   (doubao-copilot-debug-message "Received response: %s" data)
                   (let* ((choices (cdr (assq 'choices data))) ;; 获取选择列表
                           (completion (when (> (length choices) 0) ;; 获取第一个补全结果
                                         (cdr (assq 'content
                                                (cdr (assq 'message
                                                       (aref choices 0))))))))
                     (when completion
                       (funcall callback completion))))) ;; 调用回调函数
      :error (cl-function ;; 错误回调
               (lambda (&key error-thrown symbol-status response data &allow-other-keys)
                 (setq doubao-copilot--current-request nil) ;; 清空当前请求
                 (message "豆包API请求失败: %s" error-thrown) ;; 显示错误消息
                 (funcall callback nil)))))) ;; 调用回调函数

;;; Inline Ghost Text 实现

(defface doubao-copilot-ghost-text
  '((t (:foreground "gray50" :background unspecified :underline nil)))
  "用于显示 ghost text 的字体样式"
  :group 'doubao-copilot)

(defun doubao-copilot--show-inline-completion (completion)
  "显示内联补全预览（ghost text）"
  (when (and doubao-copilot-enable-inline-preview completion)
    (doubao-copilot-debug-message "Showing inline completion: %s" completion)
    ;; 清除之前的覆盖层
    (doubao-copilot--hide-inline-completion)
    ;; 创建新的覆盖层
    (setq doubao-copilot--inline-overlay
      (make-overlay (point) (point) nil nil t))
    ;; 清理补全内容，移除可能的markdown标记和多余空白
    ;; (setq completion (string-trim (replace-regexp-in-string "^```[a-zA-Z]*\n\\|```$" "" completion)))
    ;; 设置覆盖层属性
    (overlay-put doubao-copilot--inline-overlay 'after-string
      (propertize completion 'face 'doubao-copilot-ghost-text))
    (overlay-put doubao-copilot--inline-overlay 'doubao-copilot-completion completion)
    (overlay-put doubao-copilot--inline-overlay 'evaporate t))) ;; 自动清理

(defun doubao-copilot--hide-inline-completion ()
  "隐藏内联补全预览"
  (when doubao-copilot--inline-overlay
    (doubao-copilot-debug-message "Hiding inline completion")
    (delete-overlay doubao-copilot--inline-overlay) ;; 删除覆盖层
    (setq doubao-copilot--inline-overlay nil))) ;; 清空引用

(defun doubao-copilot-accept-completion ()
  "接受当前显示的补全"
  (interactive)
  (when doubao-copilot--inline-overlay
    (doubao-copilot-debug-message "Accepting completion")
    (let ((completion (overlay-get doubao-copilot--inline-overlay 'doubao-copilot-completion)))
      (when completion
        (insert completion) ;; 插入补全内容
        (doubao-copilot--hide-inline-completion) ;; 隐藏预览
        ;; 清理候选状态
        (setq doubao-copilot--completion-candidates nil)
        (setq doubao-copilot--current-candidate-index 0)))))

;;; 补全处理函数

(defun doubao-copilot--handle-completion-response (completion)
  "处理从API返回的补全结果."
  (doubao-copilot-debug-message "Handling completion response: %s" completion)
  (when completion
    (let ((cleaned-completion (string-trim
                                (replace-regexp-in-string "^```[a-zA-Z]*\n\\|```$" ""
                                  (replace-regexp-in-string "^\n+\\|\n+$" "" completion)))))
      (doubao-copilot-debug-message "Cleaned completion: %s" cleaned-completion)
      (when (not (string-empty-p cleaned-completion))
        ;; 缓存补全结果
        (puthash (cons (point) (buffer-substring-no-properties (point-min) (point-max)))
          cleaned-completion
          doubao-copilot--completion-cache)
        ;; 显示内联补全
        (doubao-copilot--show-inline-completion cleaned-completion)
        ;; 更新最后补全位置
        (setq doubao-copilot--last-completion-point (point))))))

(defun doubao-copilot--request-completion ()
  "请求代码补全"
  (when (and (not (minibufferp)) ;; 不在迷你缓冲区中
          (member (doubao-copilot--get-current-language) ;; 支持的语言
            doubao-copilot-supported-languages))
    (let* ((language (doubao-copilot--get-current-language)) ;; 获取当前语言
            (completion-type (doubao-copilot--detect-completion-type)) ;; 检测补全类型
            (context (list :editor (doubao-copilot--get-editor-context) ;; 收集所有上下文
                       :file (doubao-copilot--get-file-context)
                       :project (doubao-copilot--get-project-context)
                       :lsp (doubao-copilot--get-lsp-context)))
            (payload (doubao-copilot--build-request-payload context completion-type language))) ;; 构建请求

      ;; 发送异步请求
      (doubao-copilot-debug-message "Requesting completion for language: %s, type: %s" language completion-type)
      ;; (doubao-copilot-debug-message "Payload: %s" (json-encode payload))
      (doubao-copilot--send-request payload #'doubao-copilot--handle-completion-response))))

;;; 自动触发逻辑

(defun doubao-copilot--should-trigger-p ()
  "判断是否应该触发自动补全"
  (and (not (minibufferp)) ;; 不在迷你缓冲区
    (> (point) 1) ;; 不在缓冲区开头
    (not (eq (point) doubao-copilot--last-completion-point)) ;; 位置发生变化
    (or (eq last-command 'self-insert-command) ;; 是插入命令
      (eq last-command 'newline) ;; 或换行命令
      (eq last-command 'indent-for-tab-command)))) ;; 或缩进命令

(defun doubao-copilot--trigger-completion ()
  "触发自动补全"
  ;; 取消之前的定时器
  (when doubao-copilot--completion-timer
    (cancel-timer doubao-copilot--completion-timer))

  ;; 隐藏之前的内联补全
  (doubao-copilot--hide-inline-completion)

  ;; 设置新的定时器
  (setq doubao-copilot--completion-timer
    (run-with-timer doubao-copilot-auto-trigger-delay nil
      #'doubao-copilot--request-completion)))

(defun doubao-copilot--post-command-hook ()
  "命令执行后的钩子函数"
  (when (and doubao-copilot-mode ;; 模式已启用
          (doubao-copilot--should-trigger-p)) ;; 应该触发补全
    (doubao-copilot--trigger-completion))) ;; 触发补全

;;; Corfu 集成

;; (defun doubao-copilot-corfu-capf ()
;;   "为 Corfu 提供的补全函数"
;;   (when (and doubao-copilot-mode ;; 模式已启用
;;           doubao-copilot--inline-overlay) ;; 有内联补全
;;     (let* ((start (point)) ;; 开始位置
;;             (end (point)) ;; 结束位置
;;             (completion (overlay-get doubao-copilot--inline-overlay 'doubao-copilot-completion))) ;; 获取补全内容
;;       (when completion
;;         (list start end (list completion) ;; 返回补全候选
;;           :exclusive 'no ;; 不排他
;;           :annotation-function (lambda (_) " (豆包AI)") ;; 注释函数
;;           :company-docsig completion))))) ;; 文档签名

;;; 手动补全命令

(defun doubao-copilot-complete ()
  "手动触发补全"
  (interactive)
  (doubao-copilot--request-completion)) ;; 请求补全
(defun doubao-copilot-dismiss ()
  "取消当前显示的补全"
  (interactive)
  (doubao-copilot--hide-inline-completion)
  (setq doubao-copilot--completion-candidates nil)
  (setq doubao-copilot--current-candidate-index 0))

(defun doubao-copilot-next-completion ()
  "获取下一个补全建议"
  (interactive)
  (when doubao-copilot--completion-candidates
    (setq doubao-copilot--current-candidate-index
      (mod (1+ doubao-copilot--current-candidate-index)
        (length doubao-copilot--completion-candidates)))
    (doubao-copilot--show-current-candidate)))

(defun doubao-copilot-previous-completion ()
  "获取上一个补全建议"
  (interactive)
  (when doubao-copilot--completion-candidates
    (setq doubao-copilot--current-candidate-index
      (mod (1- doubao-copilot--current-candidate-index)
        (length doubao-copilot--completion-candidates)))
    (doubao-copilot--show-current-candidate)))

;;; 智能TAB处理

(defun doubao-copilot-smart-tab ()
  "智能TAB处理：如果有补全则接受，否则执行默认TAB行为"
  (interactive)
  (if doubao-copilot--inline-overlay
    (doubao-copilot-accept-completion)
    (let ((original-binding (or (key-binding (kbd "TAB")) 'indent-for-tab-command)))
      (call-interactively original-binding))))

;;; 键绑定设置

(defvar doubao-copilot-mode-map
  (let ((map (make-sparse-keymap))) ;; 创建稀疏键盘映射
    (define-key map (kbd "C-c d c") 'doubao-copilot-complete) ;; 手动补全
    (define-key map (kbd "C-c d a") 'doubao-copilot-accept-completion) ;; 接受补全
    (define-key map (kbd "C-c d n") 'doubao-copilot-next-completion) ;; 下一个补全
    (define-key map (kbd "C-c d p") 'doubao-copilot-previous-completion) ;; 上一个补全
    (define-key map (kbd "C-c d d") 'doubao-copilot-dismiss) ;; 取消补全
    (define-key map (kbd "TAB") 'doubao-copilot-smart-tab) ;; 智能TAB
    (define-key map (kbd "<tab>") 'doubao-copilot-smart-tab) ;; 智能TAB（兼容性）
    map) ;; 返回键盘映射
  "豆包补全模式的键盘映射")

;;; 配置管理函数

(defun doubao-copilot-configure-api (api-key &optional api-url model)
  "配置豆包API参数"
  (interactive "sAPI Key: \nsAPI URL (可选): \nsModel (可选): ")
  (setq doubao-copilot-api-key api-key) ;; 设置API密钥
  (when (and api-url (not (string-empty-p api-url))) ;; 设置API URL
    (setq doubao-copilot-api-url api-url))
  (when (and model (not (string-empty-p model))) ;; 设置模型
    (setq doubao-copilot-model model))
  (message "豆包API配置已更新")) ;; 显示确认消息

(defun doubao-copilot-toggle-inline-preview ()
  "切换内联预览功能"
  (interactive)
  (setq doubao-copilot-enable-inline-preview
    (not doubao-copilot-enable-inline-preview)) ;; 切换状态
  (when (not doubao-copilot-enable-inline-preview) ;; 如果禁用了预览
    (doubao-copilot--hide-inline-completion)) ;; 隐藏当前预览
  (message "内联预览已%s"
    (if doubao-copilot-enable-inline-preview "启用" "禁用"))) ;; 显示状态

(defun doubao-copilot-clear-cache ()
  "清空补全缓存"
  (interactive)
  (clrhash doubao-copilot--completion-cache) ;; 清空哈希表
  (message "补全缓存已清空")) ;; 显示确认消息

(defun doubao-copilot-show-statistics ()
  "显示使用统计信息"
  (interactive)
  (let ((cache-size (hash-table-count doubao-copilot--completion-cache)) ;; 缓存大小
         (current-lang (doubao-copilot--get-current-language)) ;; 当前语言
         (status (if doubao-copilot-mode "已启用" "已禁用"))) ;; 模式状态
    (message "豆包补全统计: 模式状态=%s, 当前语言=%s, 缓存条目=%d"
      status current-lang cache-size))) ;; 显示统计信息

;;; 代码片段支持

(defvar doubao-copilot-snippets
  '(("python" . (("def" . "def ${1:function_name}(${2:args}):\n    \"${3:docstring}\"\n    ${4:pass}")
                  ("class" . "class ${1:ClassName}:\n    \"${2:docstring}\"\n    \n    def __init__(self${3:, args}):\n        ${4:pass}")
                  ("if" . "if ${1:condition}:\n    ${2:pass}")
                  ("for" . "for ${1:item} in ${2:iterable}:\n    ${3:pass}")
                  ("try" . "try:\n    ${1:pass}\nexcept ${2:Exception} as ${3:e}:\n    ${4:pass}")))
     ("javascript" . (("function" . "function ${1:functionName}(${2:args}) {\n    ${3:// body}\n}")
                       ("const" . "const ${1:name} = ${2:value};")
                       ("let" . "let ${1:name} = ${2:value};")
                       ("if" . "if (${1:condition}) {\n    ${2:// body}\n}")
                       ("for" . "for (${1:let i = 0}; ${2:i < length}; ${3:i++}) {\n    ${4:// body}\n}")))
     ("go" . (("func" . "func ${1:functionName}(${2:args}) ${3:returnType} {\n    ${4:// body}\n}")
               ("if" . "if ${1:condition} {\n    ${2:// body}\n}")
               ("for" . "for ${1:i := 0}; ${2:i < length}; ${3:i++} {\n    ${4:// body}\n}")
               ("struct" . "type ${1:StructName} struct {\n    ${2:// fields}\n}")
               ("interface" . "type ${1:InterfaceName} interface {\n    ${2:// methods}\n}")))
     ("vue" . (("template" . "<template>\n  <div>\n    ${1:content}\n  </div>\n</template>")
                ("script" . "<script>\nexport default {\n  name: '${1:ComponentName}',\n  ${2:// component options}\n}\n</script>")
                ("style" . "<style${1: scoped}>\n${2:/* styles */}\n</style>")
                ("computed" . "computed: {\n  ${1:propertyName}() {\n    ${2:// computation}\n  }\n}")
                ("methods" . "methods: {\n  ${1:methodName}() {\n    ${2:// method body}\n  }\n}"))))
  "不同语言的代码片段模板")

(defun doubao-copilot--expand-snippet (snippet-content)
  "展开代码片段（简单实现，不依赖yasnippet）"
  (let ((content snippet-content) ;; 片段内容
         (placeholder-num 1)) ;; 占位符编号
    ;; 替换占位符为简单提示
    (while (string-match "\\${\\([0-9]+\\):\\([^}]*\\)}" content)
      (setq content (replace-match (match-string 2 content) t t content)))
    ;; 移除简单占位符
    (while (string-match "\\${[0-9]+}" content)
      (setq content (replace-match "" t t content)))
    content)) ;; 返回处理后的内容

(defun doubao-copilot-insert-snippet (snippet-key)
  "插入代码片段"
  (interactive
    (let* ((language (doubao-copilot--get-current-language)) ;; 获取当前语言
            (snippets (cdr (assoc language doubao-copilot-snippets))) ;; 获取语言片段
            (choices (mapcar #'car snippets))) ;; 获取片段选项
      (list (completing-read "选择片段: " choices nil t)))) ;; 交互式选择
  (let* ((language (doubao-copilot--get-current-language)) ;; 获取当前语言
          (snippets (cdr (assoc language doubao-copilot-snippets))) ;; 获取语言片段
          (snippet-content (cdr (assoc snippet-key snippets)))) ;; 获取片段内容
    (when snippet-content
      (let ((expanded (doubao-copilot--expand-snippet snippet-content))) ;; 展开片段
        (insert expanded) ;; 插入内容
        (message "已插入代码片段: %s" snippet-key))))) ;; 显示确认消息

;;; 多候选补全支持

(defvar doubao-copilot--completion-candidates nil
  "当前补全候选列表")

(defvar doubao-copilot--current-candidate-index 0
  "当前选中的候选索引")

(defun doubao-copilot--parse-multiple-completions (response)
  "解析多个补全候选（如果API返回多个选项）"
  (if (string-match-p "\n---\n\\|\n===\n" response) ;; 检查是否包含分隔符
    (split-string response "\n\\(?:---\\|===\\)\n") ;; 按分隔符分割
    (list response))) ;; 否则返回单个补全

(defun doubao-copilot--handle-multiple-completions (completions)
  "处理多个补全候选"
  (when completions
    (setq doubao-copilot--completion-candidates
      (mapcar #'string-trim completions)) ;; 清理并存储候选
    (setq doubao-copilot--current-candidate-index 0) ;; 重置索引
    (doubao-copilot--show-current-candidate))) ;; 显示当前候选

(defun doubao-copilot--show-current-candidate ()
  "显示当前选中的候选"
  (when (and doubao-copilot--completion-candidates
          (< doubao-copilot--current-candidate-index
            (length doubao-copilot--completion-candidates)))
    (let ((current-completion (nth doubao-copilot--current-candidate-index
                                doubao-copilot--completion-candidates)))
      (doubao-copilot--show-inline-completion current-completion) ;; 显示内联补全
      ;; 在模式行显示候选信息
      (message "补全候选 %d/%d"
        (1+ doubao-copilot--current-candidate-index)
        (length doubao-copilot--completion-candidates)))))

;;; 重新实现补全处理函数以支持多候选

(defun doubao-copilot--handle-completion-response-v2 (completion)
  "处理从API返回的补全结果（支持多候选）"
  (when completion
    (let ((candidates (doubao-copilot--parse-multiple-completions completion))) ;; 解析多个候选
      ;; 缓存补全结果
      (puthash (cons (point) (buffer-substring-no-properties (point-min) (point-max)))
        candidates
        doubao-copilot--completion-cache)
      ;; 处理多个候选
      (doubao-copilot--handle-multiple-completions candidates)
      ;; 更新最后补全位置
      (setq doubao-copilot--last-completion-point (point)))))

;;; 更新下一个/上一个补全命令

(defun doubao-copilot-next-completion ()
  "切换到下一个补全候选"
  (interactive)
  (when doubao-copilot--completion-candidates
    (setq doubao-copilot--current-candidate-index
      (mod (1+ doubao-copilot--current-candidate-index) ;; 循环到下一个
        (length doubao-copilot--completion-candidates)))
    (doubao-copilot--show-current-candidate))) ;; 显示当前候选

(defun doubao-copilot-previous-completion ()
  "切换到上一个补全候选"
  (interactive)
  (when doubao-copilot--completion-candidates
    (setq doubao-copilot--current-candidate-index
      (mod (1- doubao-copilot--current-candidate-index) ;; 循环到上一个
        (length doubao-copilot--completion-candidates)))
    (doubao-copilot--show-current-candidate))) ;; 显示当前候选

;;; 主模式定义

;;;###autoload
(define-minor-mode doubao-copilot-mode
  "豆包大模型自动补全模式"
  :init-value nil ;; 默认不启用
  :lighter " 豆包" ;; 模式行显示文字
  :keymap doubao-copilot-mode-map ;; 键盘映射
  :group 'doubao-copilot ;; 所属组
  (cond
    (doubao-copilot-mode ;; 启用模式时
      ;; 检查API配置
      (unless (and doubao-copilot-api-key
                (not (string-empty-p doubao-copilot-api-key)))
        (user-error "请先配置豆包API密钥: M-x doubao-copilot-configure-api")) ;; 检查API密钥

      ;; 添加钩子函数
      (add-hook 'post-command-hook #'doubao-copilot--post-command-hook nil t) ;; 添加命令后钩子
      (add-hook 'kill-buffer-hook #'doubao-copilot--cleanup-buffer nil t) ;; 添加缓冲区清理钩子


      ;; 显示启用消息
      (message "豆包补全模式已启用 - 语言: %s" (doubao-copilot--get-current-language)))

    (t ;; 禁用模式时
      ;; 移除钩子函数
      (remove-hook 'post-command-hook #'doubao-copilot--post-command-hook t) ;; 移除命令后钩子
      (remove-hook 'kill-buffer-hook #'doubao-copilot--cleanup-buffer t) ;; 移除缓冲区清理钩子

      ;; 清理状态
      (doubao-copilot--cleanup-buffer) ;; 清理缓冲区


      ;; 显示禁用消息
      (message "豆包补全模式已禁用"))))

;;; 缓冲区清理函数

(defun doubao-copilot--cleanup-buffer ()
  "清理缓冲区相关资源"
  ;; 取消定时器
  (when doubao-copilot--completion-timer
    (cancel-timer doubao-copilot--completion-timer) ;; 取消补全定时器
    (setq doubao-copilot--completion-timer nil))


  ;; 取消请求
  (when doubao-copilot--current-request
    (request-abort doubao-copilot--current-request) ;; 取消当前请求
    (setq doubao-copilot--current-request nil))

  ;; 清理覆盖层
  (doubao-copilot--hide-inline-completion) ;; 隐藏内联补全

  ;; 清理候选列表
  (setq doubao-copilot--completion-candidates nil) ;; 清空候选列表
  (setq doubao-copilot--current-candidate-index 0)) ;; 重置索引

;;; 全局启用函数

;;;###autoload
(define-globalized-minor-mode global-doubao-copilot-mode
  doubao-copilot-mode
  (lambda ()
    (when (and (not (minibufferp)) ;; 不在迷你缓冲区
            (member (doubao-copilot--get-current-language) ;; 支持的语言
              doubao-copilot-supported-languages))
      (doubao-copilot-mode 1))) ;; 启用模式
  :group 'doubao-copilot) ;; 所属组

;;; 诊断和调试函数

(defun doubao-copilot-diagnose ()
  "诊断配置和运行状态"
  (interactive)
  (let ((diagnosis (list))) ;; 诊断结果列表

    ;; 检查API配置
    (push (format "API密钥: %s"
            (if (and doubao-copilot-api-key (not (string-empty-p doubao-copilot-api-key)))
              "已配置" "未配置")) diagnosis)
    (push (format "API地址: %s" doubao-copilot-api-url) diagnosis)
    (push (format "模型: %s" doubao-copilot-model) diagnosis)

    ;; 检查模式状态
    (push (format "模式状态: %s" (if doubao-copilot-mode "已启用" "已禁用")) diagnosis)
    (push (format "当前语言: %s" (doubao-copilot--get-current-language)) diagnosis)
    (push (format "语言支持: %s"
            (if (member (doubao-copilot--get-current-language) doubao-copilot-supported-languages)
              "是" "否")) diagnosis)

    ;; 检查集成状态
    (push (format "LSP集成: %s" (if (and doubao-copilot-enable-lsp-integration (eglot-managed-p))
                                  "已启用" "未启用")) diagnosis)
    (push (format "内联预览: %s" (if doubao-copilot-enable-inline-preview "已启用" "已禁用")) diagnosis)

    ;; 检查缓存状态
    (push (format "缓存条目: %d" (hash-table-count doubao-copilot--completion-cache)) diagnosis)
    (push (format "当前候选: %d" (length doubao-copilot--completion-candidates)) diagnosis)

    ;; 显示诊断结果
    (with-output-to-temp-buffer "*豆包补全诊断*" ;; 在临时缓冲区显示
      (dolist (item (reverse diagnosis)) ;; 反转列表以正确显示顺序
        (princ (concat item "\n")))))) ;; 打印每个诊断项

;;; 提供包

(provide 'doubao-copilot) ;; 提供包名

;;; doubao-copilot.el ends here
