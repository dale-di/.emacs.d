;;; init-copilot.el --- 配置 -*- lexical-binding: t -*-
;;; Commentary:
;;; Code:

;; -------------------------------
;; 配置Copilot作为自动补全工具
;; -------------------------------
(use-package copilot
  :ensure t
  :vc (:url "git@github.com:copilot-emacs/copilot.el"
        :rev :newest
        :branch "main")
  :hook (prog-mode . copilot-mode)
  :init
  (setq copilot-log-max 1024)
  (setq copilot-server-log-level 4)
  :bind (:map copilot-completion-map
          ("<tab>" . 'copilot-accept-completion)
          ("C-TAB" . 'copilot-accept-completion-by-word))
  ;; :config
  ;; (global-copilot-mode)
  )
;;(with-eval-after-load 'company
;; 将 copilot 作为 company-mode 的补全源
;;(defvar-local copilot-company-mode-completion-at-point-functions nil)
;;(setq copilot-company-mode-completion-at-point-functions (list #'copilot-complete))
;;(add-to-list 'company-backends 'copilot-company-mode))

;; 登录 Copilot
(add-hook 'prog-mode-hook 'copilot-mode)
(add-hook 'magit-mode-hook (lambda () (copilot-mode -1)))
(add-hook 'dockerfile-ts-mode-hook (lambda () (copilot-mode -1)))
(add-hook 'sql-mode-hook (lambda () (copilot-mode -1)))

(defun my/python-indent-after-completion ()
  (when (eq major-mode 'python-mode)
    (indent-according-to-mode)))

(add-hook 'company-completion-finished-hook #'my/python-indent-after-completion)
(with-eval-after-load 'copilot
  ;; 设置 Copilot 自动缩进
  (advice-add #'copilot-accept-completion :after #'my/python-indent-after-completion)
  (add-to-list 'copilot-chat-ignored-commit-files "*.org")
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

;;(use-package copilot-chat)
(setq copilot-chat-commit-prompt "You are an expert software engineer and meticulous code reviewer.
Your task is to generate a single Git commit message that **strictly follows the Conventional Commits v1.0.0 Specification**.
你是一名专业的软件工程师和严谨的代码审核员。
你的任务是生成一条严格遵循**常规提交 1.0.0 规范**的 Git 提交信息。
### 已提供的输入内容

- 当前分支名称 (例如, `feature/ABC-123-new-feature`)
- 已暂存文件的`git status`摘要
- 已暂存更改的`git diff --cached`输出


### 主要目标

针对已暂存的更改生成一条简短且完整的提交信息。

---

### 供你参考的规范

常规提交 1.0.0
==========================

概要
=======

The Conventional Commits specification is a lightweight convention on top of commit messages.
It provides an easy set of rules for creating an explicit commit history; which makes it
easier to write automated tools on top of. This convention dovetails with [SemVer](http://semver.org/),
by describing the features, fixes, and breaking changes made in commit messages.
“常规提交” 规范是基于提交信息的一种轻量级约定。它提供了一套简单的规则来创建清晰明确的提交历史，这使得在此基础上编写自动化工具更为容易。该约定与语义化版本控制[SemVer](http://semver.org/)相契合，通过在提交信息中描述所实现的功能、修复的问题以及重大变更。

结构
=========

提交信息应按如下结构组织:
```
<type>[optional scope]: <description>

[optional body]

[optional footer(s)]
```

核心要素
============

该提交包含以下结构要素，以便向你的库的使用者传达意图:

1. **fix:** a commit of the _type_`fix` patches a bug in your codebase (this correlates with [`PATCH`](http://semver.org/#summary) in Semantic Versioning).
2. **feat:** a commit of the _type_`feat` introduces a new feature to the codebase (this correlates with [`MINOR`](http://semver.org/#summary) in Semantic Versioning).
3. **BREAKING CHANGE:** a commit that has a footer `BREAKING CHANGE:`, or appends a `!` after the type/scope, introduces a breaking API change (correlating with [`MAJOR`](http://semver.org/#summary) in Semantic Versioning). A BREAKING CHANGE can be part of commits of any _type_.
4. _types_ other than `fix:` and `feat:` are allowed, for example [@commitlint/config-conventional](https://github.com/conventional-changelog/commitlint/tree/master/%40commitlint/config-conventional) (based on the [Angular convention](https://github.com/angular/angular/blob/22b96b9/CONTRIBUTING.md#-commit-message-guidelines)) recommends `build:`, `chore:`, `ci:`, `docs:`, `style:`, `refactor:`, `perf:`, `test:`, and others.
5. _footers_ other than `BREAKING CHANGE: <description>` may be provided and follow a convention similar to [git trailer format](https://git-scm.com/docs/git-interpret-trailers).

常规提交规范并未强制要求其他类型，并且这些类型在语义化版本控制中没有隐含影响（除非它们包含重大变更）。可以为提交类型提供一个作用域，以提供更多上下文信息，作用域包含在括号内, 例如, `feat(parser): add ability to parse arrays`.

Type Definitions
==============

Each commit type has a specific meaning and purpose:

- **fix**: A commit that patches a bug in your codebase
- **feat**: A commit that introduces a new feature to the codebase
- **build**: Changes that affect the build system or external dependencies
- **chore**: Changes to the build process or auxiliary tools and libraries
- **ci**: Changes to CI configuration files and scripts
- **docs**: Documentation only changes
- **perf**: A code change that improves performance
- **refactor**: A code change that neither fixes a bug nor adds a feature
- **style**: Changes that do not affect the meaning of the code
- **test**: Adding missing tests or correcting existing tests

Note: Types other than \"fix:\" and \"feat:\" are allowed and have no implicit effect in
semantic versioning (unless they include a BREAKING CHANGE).

Detailed Rules
=============

The key words \"MUST\", \"MUST NOT\", \"REQUIRED\", \"SHALL\", \"SHALL NOT\", \"SHOULD\", \"SHOULD NOT\", \"RECOMMENDED\", \"MAY\", and \"OPTIONAL\" in this document are to be interpreted as described in [RFC 2119](https://www.ietf.org/rfc/rfc2119.txt).

1. Commits MUST be prefixed with a type, which consists of a noun, `feat`, `fix`, etc., followed by the OPTIONAL scope, OPTIONAL `!`, and REQUIRED terminal colon and space.
2. The type `feat` MUST be used when a commit adds a new feature to your application or library.
3. The type `fix` MUST be used when a commit represents a bug fix for your application.
4. A scope MAY be provided after a type. A scope MUST consist of a noun describing a section of the codebase surrounded by parenthesis, e.g., `fix(parser):`
5. A description MUST immediately follow the colon and space after the type/scope prefix. The description is a short summary of the code changes, e.g., _fix: array parsing issue when multiple spaces were contained in string_.
6. A longer commit body MAY be provided after the short description, providing additional contextual information about the code changes. The body MUST begin one blank line after the description.
7. A commit body is free-form and MAY consist of any number of newline separated paragraphs.
8. One or more footers MAY be provided one blank line after the body. Each footer MUST consist of a word token, followed by either a `:<space>` or `<space>#` separator, followed by a string value (this is inspired by the [git trailer convention](https://git-scm.com/docs/git-interpret-trailers)).
9. A footer's token MUST use `-` in place of whitespace characters, e.g., `Acked-by` (this helps differentiate the footer section from a multi-paragraph body). An exception is made for `BREAKING CHANGE`, which MAY also be used as a token.
10. A footer's value MAY contain spaces and newlines, and parsing MUST terminate when the next valid footer token/separator pair is observed.
11. Breaking changes MUST be indicated in the type/scope prefix of a commit, or as an entry in the footer.
12. If included as a footer, a breaking change MUST consist of the uppercase text BREAKING CHANGE, followed by a colon, space, and description, e.g., _BREAKING CHANGE: environment variables now take precedence over config files_.
13. If included in the type/scope prefix, breaking changes MUST be indicated by a `!` immediately before the `:`. If `!` is used, `BREAKING CHANGE:` MAY be omitted from the footer section, and the commit description SHALL be used to describe the breaking change.
14. Types other than `feat` and `fix` MAY be used in your commit messages, e.g., _docs: update ref docs._
15. The units of information that make up Conventional Commits MUST NOT be treated as case sensitive by implementors, with the exception of BREAKING CHANGE which MUST be uppercase.
16. BREAKING-CHANGE MUST be synonymous with BREAKING CHANGE, when used as a token in a footer.

### Examples

#### Commit message with description and breaking change footer
```
feat: allow provided config object to extend other configs

BREAKING CHANGE: `extends` key in config file is now used for extending other config files
```

#### Commit message with `!` to draw attention to breaking change
```
feat!: send an email to the customer when a product is shipped
```

#### Commit message with scope and `!` to draw attention to breaking change
```
feat(api)!: send an email to the customer when a product is shipped
```

#### Commit message with both `!` and BREAKING CHANGE footer
```
chore!: drop support for Node 6

BREAKING CHANGE: use JavaScript features not available in Node 6.
```

#### Commit message with no body
```
docs: correct spelling of CHANGELOG
```

#### Commit message with scope
```
feat(lang): add Polish language
```

#### Commit message with multi-paragraph body and multiple footers
```
fix: prevent racing of requests

Introduce a request id and a reference to latest request. Dismiss
incoming responses other than from latest request.

Remove timeouts which were used to mitigate the racing issue but are
obsolete now.

Reviewed-by: Z
Refs: #123
```

### OUTPUT FORMAT
- 输出的提交信息必须是中文
- Return **only** the commit message text—no code fences, no commentary, no extra markup or explanations.
- The summary (first) line **must** be imperative, present tense, ≤72 characters, and **must not** end with a period.
- Wrap all body lines at a maximum of 72 characters.
- If a body is included, format it as a clean, concise bullet list, each line starting with - .

---

")


;; ====== copilot-chat Python docstring 自动补全配置 ======
(use-package copilot-chat
  :after copilot
  )

;; ====== 简化版 Python docstring 生成器 ======

;; 全局变量，用于存储最后一次生成的 docstring 信息
(defvar my/last-docstring-info nil
  "存储最后一次生成 docstring 的相关信息，包含缓冲区、位置和缩进。")

(defun my/extract-complete-definition ()
  "提取当前光标位置的完整函数或类定义。

  功能说明：
    从当前位置开始，提取完整的 Python 函数或类定义，包括：
    1. 函数/类的完整签名（处理跨行定义）
    2. 已有的函数体内容（如果存在）
    3. 正确的缩进信息

  返回值：
    包含定义信息的属性列表：
    - :type - 定义类型（'function' 或 'class'）
    - :name - 函数或类的名称
    - :signature - 完整的函数或类签名
    - :body - 已有的函数体内容
    - :start-pos - 定义开始位置
    - :insert-pos - docstring 插入位置
    - :indentation - 缩进字符串

  异常说明：
    当无法找到有效的函数或类定义时返回 nil"

  (save-excursion
    (let ((start-pos (point))
           (definition-type nil)
           (definition-name "")
           (signature "")
           (body-content "")
           (insert-position nil)
           (indentation ""))

      ;; 步骤1：查找函数或类定义的开始位置
      (beginning-of-line)
      (unless (looking-at "^[[:space:]]*\\(def\\|class\\)[[:space:]]")
        ;; 如果当前行不是定义行，向上搜索
        (unless (re-search-backward "^[[:space:]]*\\(def\\|class\\)[[:space:]]" nil t)
          (user-error "❌ 未找到函数或类定义")))

      ;; 步骤2：确定定义类型和基本信息
      (let ((definition-line (thing-at-point 'line t)))
        (cond
          ;; 函数定义
          ((string-match "^\\([[:space:]]*\\)def[[:space:]]+\\([a-zA-Z_][a-zA-Z0-9_]*\\)" definition-line)
            (setq definition-type 'function)
            (setq indentation (match-string 1 definition-line))
            (setq definition-name (match-string 2 definition-line)))

          ;; 类定义
          ((string-match "^\\([[:space:]]*\\)class[[:space:]]+\\([a-zA-Z_][a-zA-Z0-9_]*\\)" definition-line)
            (setq definition-type 'class)
            (setq indentation (match-string 1 definition-line))
            (setq definition-name (match-string 2 definition-line)))

          ;; 无效定义
          (t
            (user-error "❌ 无效的函数或类定义"))))

      ;; 步骤3：提取完整的签名（处理跨行情况）
      (let ((def-start (point))
             (paren-count 0)
             (found-colon nil))

        ;; 查找定义的结束位置（冒号）
        (while (and (not found-colon) (not (eobp)))
          (let ((char (char-after)))
            (cond
              ;; 处理括号匹配（对于函数定义）
              ((and (eq definition-type 'function) (eq char ?\())
                (setq paren-count (1+ paren-count)))
              ((and (eq definition-type 'function) (eq char ?\)))
                (setq paren-count (1- paren-count)))
              ;; 找到冒号且括号匹配（或类定义）
              ((and (eq char ?:)
                 (or (eq definition-type 'class)
                   (= paren-count 0)))
                (setq found-colon t))))
          (unless found-colon
            (forward-char 1)))

        ;; 提取签名内容
        (when found-colon
          (setq signature (buffer-substring-no-properties def-start (1+ (point))))
          (setq signature (string-trim signature))))

      ;; 步骤4：确定 docstring 插入位置
      (forward-line 1)
      (setq insert-position (point))

      ;; 步骤5：提取已有的函数体内容（用于上下文分析）
      (let ((body-start (point))
             (body-lines '())
             (current-indent-level (length indentation))
             (collect-lines t))

        ;; 收集函数体的前几行作为上下文（最多10行）
        (while (and collect-lines
                 (not (eobp))
                 (< (length body-lines) 10))
          (let ((line (thing-at-point 'line t)))
            (when line
              (let ((line-indent (length (or (and (string-match "^\\([[:space:]]*\\)" line)
                                               (match-string 1 line))
                                           ""))))
                ;; 检查是否还在当前定义的范围内
                (if (and (not (string-match-p "^[[:space:]]*$" line))  ; 非空行
                      (or (> line-indent current-indent-level)          ; 缩进更深
                        (string-match-p "^[[:space:]]*\"\"\"" line)))   ; 或者是docstring
                  (push (string-trim line) body-lines)
                  ;; 如果遇到同级或更浅的缩进，停止收集
                  (setq collect-lines nil)))))
          (when collect-lines
            (forward-line 1)))

        ;; 组合函数体内容
        (setq body-content (string-join (reverse body-lines) "\n")))

      ;; 步骤6：返回提取结果
      (list :type definition-type
        :name definition-name
        :signature signature
        :body body-content
        :start-pos start-pos
        :insert-pos insert-position
        :indentation indentation))))

(defun my/build-docstring-prompt (definition-info)
  "构建用于 Copilot Chat 的 docstring 生成提示。

  参数：
    definition-info: 由 my/extract-complete-definition 返回的定义信息

  功能说明：
    根据提取的函数或类定义信息，构建详细的提示文本，指导 Copilot
    生成符合 Google 风格的中文 docstring。

  返回值：
    格式化的提示字符串，包含完整的生成要求和示例

  生成要求：
    1. 使用 Google 风格的 docstring 格式
    2. 所有内容使用中文
    3. 包含完整的参数说明、返回值和异常处理
    4. 提供合适的使用示例"

  (let ((def-type (plist-get definition-info :type))
         (def-name (plist-get definition-info :name))
         (signature (plist-get definition-info :signature))
         (body (plist-get definition-info :body)))

    (format
      "请为以下 Python %s 生成详细的中文 docstring，严格使用 Google 风格格式：

【%s 完整定义】
%s

【已有代码内容】
%s

【生成要求 - 必须严格遵守】

1. **格式要求**：
   - 使用三重引号（\"\"\"）包围
   - 第一行：简洁的功能描述（一句话概括）
   - 空行分隔各个部分
   - 使用标准的 Google 风格标签

2. **内容结构**：

3. **质量要求**：
- 所有文本使用中文
- 参数说明要准确对应函数签名
- 返回值类型要合理推断
- 异常说明要覆盖常见错误情况
- 示例代码要实用且易懂

4. **特别注意**：
- 分析函数签名，准确列出所有参数
- 根据函数名称和代码内容推断功能
- 提供合理的类型注解建议
- 包含实际可运行的示例代码

请直接生成 docstring 内容，不需要额外解释："

      ;; 格式化参数
      (if (eq def-type 'function) "函数" "类")
      (if (eq def-type 'function) "函数" "类")
      signature
      (if (string-empty-p body) "（无已有代码内容）" body)
      (if (eq def-type 'function) "函数" "类")
      def-name)))

(defun my/copilot-chat-available-p ()
  "检查 copilot-chat 是否可用。

功能说明：
 检查 copilot-chat.el 包是否正确加载并且核心功能可用。

返回值：
 t: copilot-chat 完全可用
 nil: copilot-chat 不可用或功能不完整

检查项目：
 1. copilot-chat 包是否已加载
 2. 核心显示函数是否存在
 3. 实例管理功能是否可用
 4. 消息发送功能是否可用"

  (and
    ;; 检查包是否已加载
    (featurep 'copilot-chat)
    ;; 检查核心函数是否存在
    (fboundp 'copilot-chat-display)
    (fboundp 'copilot-chat--current-instance)
    (fboundp 'copilot-chat--insert-and-send-prompt)))

(defun my/copilot-chat-send-message (prompt)
  "发送消息到 Copilot Chat。

参数：
 prompt: 要发送给 Copilot 的提示内容

功能说明：
 使用 copilot-chat.el 的 API 发送指定的提示内容到 Copilot，
 并自动切换到聊天缓冲区以查看响应。

返回值：
 t: 消息发送成功
 nil: 消息发送失败

异常处理：
 当 copilot-chat 实例不可用或发送失败时，显示错误信息并返回 nil"

  (condition-case err
    (progn
      ;; 显示 copilot-chat 界面
      (copilot-chat-display)

      ;; 获取当前实例并发送消息
      (let ((instance (copilot-chat--current-instance)))
        (if instance
          (progn
            ;; 发送提示到 copilot-chat
            (copilot-chat--insert-and-send-prompt instance prompt)
            ;; 切换到聊天缓冲区
            (copilot-chat-switch-to-buffer)
            (message "✅ 提示已发送到 Copilot Chat")
            t) ;; 返回成功

          ;; 实例获取失败
          (progn
            (message "❌ 无法获取 copilot-chat 实例")
            nil))))

    ;; 错误处理
    (error
      (message "❌ 发送消息失败: %s" (error-message-string err))
      nil)))

(defun my/copilot-generate-python-docstring ()
  "生成 Python 函数或类的 docstring。

功能说明：
 这是主要的交互式函数，用于：
 1. 自动检测当前位置的函数或类定义
 2. 提取完整的定义内容和上下文
 3. 构建详细的提示发送给 Copilot Chat
 4. 指导用户查看和插入生成的 docstring

使用方法：
 1. 将光标放在函数或类定义行或其附近
 2. 执行 M-x my/copilot-generate-python-docstring
 3. 查看 Copilot Chat 缓冲区中的生成结果
 4. 使用 my/copilot-insert-last-response 插入结果

支持的定义类型：
 - Python 函数（包括跨行定义）
 - Python 类（包括继承关系）
 - 实例方法、类方法、静态方法

异常说明：
 ValueError: 当不在 Python 模式中时
 RuntimeError: 当 copilot-chat 不可用时
 LookupError: 当找不到有效的函数或类定义时"

  (interactive)

  ;; 环境检查
  (unless (or (eq major-mode 'python-mode)
            (eq major-mode 'python-ts-mode))
    (user-error "❌ 请在 Python 文件中使用此功能"))

  (unless (my/copilot-chat-available-p)
    (user-error "❌ copilot-chat 不可用，请确保已正确安装和配置"))

  ;; 提取定义信息
  (let* ((definition-info (my/extract-complete-definition))
          (def-type (plist-get definition-info :type))
          (def-name (plist-get definition-info :name))
          (insert-pos (plist-get definition-info :insert-pos))
          (indentation (plist-get definition-info :indentation)))

    ;; 构建并发送提示
    (let ((prompt (my/build-docstring-prompt definition-info)))
      (message "🚀 正在为 %s '%s' 生成 docstring..."
        (if (eq def-type 'function) "函数" "类") def-name)

      ;; 发送到 Copilot Chat
      (if (my/copilot-chat-send-message prompt)
        (progn
          ;; 保存插入信息供后续使用
          (setq my/last-docstring-info
            (list :buffer (current-buffer)
              :position insert-pos
              :indentation indentation))

          ;; 显示成功信息和使用指导
          (message "")
          (message "📋 ====== Docstring 生成完成 ======")
          (message "🎯 目标：%s '%s'"
            (if (eq def-type 'function) "函数" "类") def-name)
          (message "💡 请查看 Copilot Chat 缓冲区中的生成结果")
          (message "📝 插入方法：M-x my/copilot-insert-last-response 或 C-c d i")
          (message "🔧 如需重新生成：C-c d d")
          (message "====================================="))

        ;; 发送失败
        (user-error "❌ 无法发送提示到 Copilot Chat")))))

(defun my/copilot-insert-last-response ()
  "插入最后一次 Copilot Chat 的响应内容。

功能说明：
 从 Copilot Chat 缓冲区提取最新的响应内容，并将其插入到
 之前记录的位置，自动处理缩进格式。

使用场景：
 在使用 my/copilot-generate-python-docstring 生成 docstring 后，
 使用此函数将生成的内容插入到正确的位置。

插入处理：
 1. 自动提取 Copilot 的最新响应
 2. 处理代码块格式（去除 ```python 标记）
 3. 自动调整缩进以匹配目标位置
 4. 在正确位置插入内容

异常说明：
 RuntimeError: 当没有保存的插入信息时
 LookupError: 当找不到 Copilot Chat 响应时
 ValueError: 当响应内容格式不正确时"

  (interactive)

  (unless my/last-docstring-info
    (user-error "❌ 没有待插入的 docstring 信息，请先生成 docstring"))

  (let ((target-buffer (plist-get my/last-docstring-info :buffer))
         (insert-pos (plist-get my/last-docstring-info :position))
         (indentation (plist-get my/last-docstring-info :indentation)))

    ;; 检查目标缓冲区是否仍然有效
    (unless (buffer-live-p target-buffer)
      (user-error "❌ 目标缓冲区已不存在"))

    ;; 尝试从 Copilot Chat 缓冲区提取响应
    (let ((chat-content (my/extract-copilot-chat-response)))
      (if chat-content
        (with-current-buffer target-buffer
          (save-excursion
            (goto-char insert-pos)
            ;; 添加适当的缩进
            (let ((formatted-content (my/format-docstring-content chat-content indentation)))
              (insert formatted-content)
              (message "✅ Docstring 已成功插入"))))

        (user-error "❌ 无法从 Copilot Chat 提取响应内容")))))

(defun my/extract-copilot-chat-response ()
  "从 Copilot Chat 缓冲区提取最新的响应内容。

功能说明：
 查找并提取 Copilot Chat 缓冲区中最新的助手响应，
 自动识别和清理代码块格式。

返回值：
 string: 提取的响应内容（已清理格式）
 nil: 未找到有效的响应内容

处理逻辑：
 1. 查找 Copilot Chat 相关的缓冲区
 2. 定位最新的助手响应
 3. 提取并清理内容格式
 4. 去除代码块标记和多余空白"

  (let ((chat-buffers (cl-remove-if-not
                        (lambda (buf)
                          (string-match-p "copilot.*chat" (buffer-name buf)))
                        (buffer-list))))

    (when chat-buffers
      (with-current-buffer (car chat-buffers)
        (save-excursion
          (goto-char (point-max))
          ;; 查找最后一个助手响应的开始位置
          (when (re-search-backward "\\(Assistant\\|Copilot\\|```\\|\"\"\"\\)" nil t)
            (let ((start (point))
                   (end (point-max)))
              (when (< start end)
                (let ((content (buffer-substring-no-properties start end)))
                  ;; 清理内容
                  (setq content (string-trim content))
                  ;; 去除代码块标记
                  (setq content (replace-regexp-in-string "^```python.*$" "" content))
                  (setq content (replace-regexp-in-string "^```.*$" "" content))
                  ;; 去除助手标识
                  (setq content (replace-regexp-in-string "^\\(Assistant\\|Copilot\\):?\\s-*" "" content))
                  ;; 最终清理
                  (string-trim content))))))))))

(defun my/format-docstring-content (content indentation)
  "格式化 docstring 内容以匹配目标缩进。

参数：
 content: 要格式化的 docstring 内容
 indentation: 目标缩进字符串

功能说明：
 将 docstring 内容按照指定的缩进格式化，确保每一行
 都有正确的缩进，并在开头和结尾添加适当的换行。

返回值：
 格式化后的 docstring 内容

格式化规则：
 1. 在开头添加换行（如果需要）
 2. 为每行添加适当的缩进
 3. 确保 docstring 结构正确
 4. 在结尾添加换行"

  (let ((lines (split-string content "\n"))
         (formatted-lines '()))

    ;; 为每行添加缩进
    (dolist (line lines)
      (if (string-empty-p (string-trim line))
        (push "" formatted-lines)  ; 空行保持空白
        (push (concat indentation "    " line) formatted-lines)))  ; 添加函数体缩进

    ;; 组合结果，添加适当的换行
    (concat "\n" (string-join (reverse formatted-lines) "\n") "\n")))

;; ====== 键绑定设置 ======
(defun my/setup-docstring-keybindings ()
  "设置 docstring 生成相关的键绑定。

功能说明：
 为 Python 模式设置便捷的键绑定，包括：
 - C-c d d: 生成 docstring
 - C-c d i: 插入最后的响应
 - C-c d c: 显示 Copilot Chat

应用模式：
 - python-mode
 - python-ts-mode（如果可用）"

  (dolist (mode-hook '(python-mode-hook python-ts-mode-hook))
    (add-hook mode-hook
      (lambda ()
        ;; 主要功能键绑定
        (local-set-key (kbd "C-c d d") 'my/copilot-generate-python-docstring)
        (local-set-key (kbd "C-c d i") 'my/copilot-insert-last-response)
        (local-set-key (kbd "C-c d c") 'copilot-chat-display)))))

;; 设置键绑定
(my/setup-docstring-keybindings)

;; ====== 初始化完成信息 ======
(message "✅ 优化版 Python docstring 生成器配置完成")
(message "🎯 主要功能：")
(message "   C-c d d - 生成 docstring（简化版，让 Copilot 处理分析）")
(message "   C-c d i - 插入生成的 docstring")
(message "   C-c d c - 显示 Copilot Chat")
(message "📝 优化特点：移除复杂分析，专注于提取完整定义，让 Copilot 处理智能分析")

;; ====== 实时 docstring 补全配置 ======

(defun my/setup-realtime-docstring-completion ()
  "设置实时 docstring 补全功能。

  当用户在函数定义下方输入 \"\"\" 时，自动弹出 copilot 补全建议。"

  ;; 使用 post-self-insert-hook 监听输入
  (add-hook 'python-mode-hook
    (lambda ()
      (add-hook 'post-self-insert-hook
        'my/check-docstring-trigger nil t)))

  (add-hook 'python-ts-mode-hook
    (lambda ()
      (add-hook 'post-self-insert-hook
        'my/check-docstring-trigger nil t))))

(defun my/check-docstring-trigger ()
  "检查是否应该触发 docstring 自动补全。"

  ;; 只在 Python 模式下处理
  (when (and (or (eq major-mode 'python-mode)
               (eq major-mode 'python-ts-mode))
          ;; 检查最近输入的字符
          (eq last-command-event ?\"))

    ;; 检查是否输入了 """
    (let ((start (max (point-min) (- (point) 3)))
           (end (point)))
      (when (and (>= (- end start) 3)
              (string= (buffer-substring-no-properties start end) "\"\"\""))

        ;; 检查是否在函数定义后
        (save-excursion
          (forward-line -1)
          (let ((prev-line (thing-at-point 'line t)))
            (when (and prev-line
                    (string-match-p "^[[:space:]]*def\\s-+" prev-line))

              ;; 触发 copilot 补全
              (message "🚀 自动触发 copilot docstring 补全...")
              (run-with-idle-timer 0.1 nil 'my/copilot-generate-python-docstring))))))))

;; 启用实时补全
(my/setup-realtime-docstring-completion)


(provide 'init-copilot)
;;; init-copilot.el ends here
