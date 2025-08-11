;; init-org.el --- Initialize Org configurations.	-*- lexical-binding: t -*-

;; Copyright (C) 2006-2025 Vincent Zhang

;; Author: Vincent Zhang <seagle0128@gmail.com>
;; URL: https://github.com/seagle0128/.emacs.d

;; This file is not part of GNU Emacs.
;;
;; This program is free software; you can redistribute it and/or
;; modify it under the terms of the GNU General Public License as
;; published by the Free Software Foundation; either version 3, or
;; (at your option) any later version.
;;
;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
;; General Public License for more details.
;;
;; You should have received a copy of the GNU General Public License
;; along with this program; see the file COPYING.  If not, write to
;; the Free Software Foundation, Inc., 51 Franklin Street, Fifth
;; Floor, Boston, MA 02110-1301, USA.
;;

;;; Commentary:
;;
;; Org 模式配置。
;;

;;; Code:

;; 在编译时执行，确保 'init-custom 文件被加载。
(eval-when-compile
  (require 'init-custom))


;; 配置 `org` 包。
(use-package org
  :ensure nil ;; 不自动安装，假设已内置或手动安装。
  ;; 自定义 `org-ellipsis` 字体，使其前景颜色未指定（通常表示透明或继承）。
  :custom-face (org-ellipsis ((t (:foreground unspecified))))
  ;; 定义一个漂亮的 Org 模板 Hydra 菜单。
  :pretty-hydra
  ;; 参考 `org-structure-template-alist' 获取更多模板信息。
  ((:title (pretty-hydra-title "Org Template" 'sucicon "nf-custom-orgmode" :face 'nerd-icons-green) ;; Hydra 菜单标题，带有图标和颜色。
     :color blue :quit-key ("q" "C-g")) ;; 菜单颜色和退出键。
    ("Basic" ;; 基本模板组。
      (("a" (hot-expand "<a") "ascii") ;; 插入 ASCII 块。
        ("c" (hot-expand "<c") "center") ;; 插入居中块。
        ("C" (hot-expand "<C") "comment") ;; 插入注释块。
        ("x" (hot-expand "<e") "example") ;; 插入示例块。
        ("E" (hot-expand "<E") "export") ;; 插入导出块。
        ("h" (hot-expand "<h") "html") ;; 插入 HTML 块。
        ("l" (hot-expand "<l") "latex") ;; 插入 LaTeX 块。
        ("n" (hot-expand "<n") "note") ;; 插入笔记块。
        ("o" (hot-expand "<q") "quote") ;; 插入引用块。
        ("v" (hot-expand "<v") "verse")) ;; 插入诗歌块。
      "Head" ;; 头部模板组。
      (("i" (hot-expand "<i") "index") ;; 插入索引块。
        ("A" (hot-expand "<A") "ASCII") ;; 插入 ASCII 艺术块。
        ("I" (hot-expand "<I") "INCLUDE") ;; 插入 INCLUDE 块。
        ("H" (hot-expand "<H") "HTML") ;; 插入 HTML 头部块。
        ("L" (hot-expand "<L") "LaTeX")) ;; 插入 LaTeX 头部块。
      "Source" ;; 源代码块模板组。
      (("s" (hot-expand "<s") "src") ;; 插入通用源代码块。
        ("e" (hot-expand "<s" "emacs-lisp") "emacs-lisp") ;; 插入 Emacs Lisp 源代码块。
        ;;("y" (hot-expand "<s" "python :results output") "python") ;; 插入 Python 源代码块，输出结果。
		("y" (hot-expand "<s" "jupyter-python :kernel http-api-python :session s1 :results output table :exports both :async yes") "python")
        ("p" (hot-expand "<s" "perl") "perl") ;; 插入 Perl 源代码块。
        ("w" (hot-expand "<s" "powershell") "powershell") ;; 插入 PowerShell 源代码块。
        ("r" (hot-expand "<s" "ruby") "ruby") ;; 插入 Ruby 源代码块。
        ("S" (hot-expand "<s" "sh") "sh") ;; 插入 Shell 源代码块。
        ("g" (hot-expand "<s" "go :imports '\(\"fmt\"\)") "golang")) ;; 插入 Go 源代码块，带导入。
      "Misc" ;; 其他模板组。
      (("m" (hot-expand "<s" "mermaid :file chart.png") "mermaid") ;; 插入 Mermaid 源代码块，生成 PNG 文件。
        ("u" (hot-expand "<s" "plantuml :file chart.png") "plantuml") ;; 插入 PlantUML 源代码块，生成 PNG 文件。
        ("Y" (hot-expand "<s" "ipython :session :exports both :results raw drawer\n$0") "ipython") ;; 插入 IPython 源代码块，支持会话，导出所有，原始结果，抽屉。
        ("P" (progn
               (insert "#+HEADERS: :results output :exports both :shebang \"#!/usr/bin/env perl\"\n") ;; 插入 Perl header。
               (hot-expand "<s" "perl")) "Perl tangled") ;; 插入 Perl tangled 源代码块。
        ("<" self-insert-command "ins")))) ;; 插入 "<" 字符。
  ;; 键绑定。
  :bind (("C-c a" . org-agenda) ;; 绑定 C-c a 到 `org-agenda`。
          ("C-c b" . org-switchb) ;; 绑定 C-c b 到 `org-switchb`。
          ("C-c x" . org-capture) ;; 绑定 C-c x 到 `org-capture`。
          :map org-mode-map ;; 针对 `org-mode-map` 的键绑定。
          ("<" . (lambda ()
                   "Insert org template." ;; 插入 Org 模板。
                   (interactive)
                   ;; 如果有活动区域或光标在行首（或空白后），则激活 org-hydra/body，否则插入 "<" 字符。
                   (if (or (region-active-p) (looking-back "^\s*" 1))
                     (org-hydra/body)
                     (self-insert-command 1)))))
  ;; 钩子。
  :hook (((org-babel-after-execute org-mode) . org-redisplay-inline-images) ; 显示图片。
          (org-mode . (lambda ()
                        "Beautify org symbols." ;; 美化 Org 符号。
                        ;; 如果 `centaur-prettify-org-symbols-alist` 存在，则添加到 `prettify-symbols-alist`。
                        (when centaur-prettify-org-symbols-alist
                          (if prettify-symbols-alist
                            (push centaur-prettify-org-symbols-alist prettify-symbols-alist)
                            (setq prettify-symbols-alist centaur-prettify-org-symbols-alist)))
                        (prettify-symbols-mode 1))) ;; 启用 `prettify-symbols-mode`。
          (org-indent-mode . (lambda()
                               (diminish 'org-indent-mode) ;; 减少 `org-indent-mode` 的显示。
                               ;; HACK: 解决使用括号时文本移动的问题。
                               ;; @see https://github.com/seagle0128/.emacs.d/issues/88
                               (make-variable-buffer-local 'show-paren-mode) ;; 使 `show-paren-mode` 成为缓冲区局部变量。
                               (setq show-paren-mode nil)))) ;; 禁用 `show-paren-mode`。
  :config
  ;; 用于 Hydra。
  (defun hot-expand (str &optional mod)
    "Expand org template.

STR is a structure template string recognised by org like <s. MOD is a
string with additional parameters to add the begin line of the
structure element. HEADER string includes more parameters that are
prepended to the element after the #+HEADER: tag." ;; 扩展 Org 模板。
    (let (text)
      (when (region-active-p) ;; 如果有活动区域。
        (setq text (buffer-substring (region-beginning) (region-end))) ;; 获取区域文本。
        (delete-region (region-beginning) (region-end))) ;; 删除区域。
      (insert str) ;; 插入模板字符串。
      (if (fboundp 'org-try-structure-completion) ;; 如果函数 `org-try-structure-completion` 存在（Org 9 之前）。
        (org-try-structure-completion) ; < org 9 ;; 尝试结构补全。
        (progn
          ;; Org 9 之后的新模板扩展方式。
          (require 'org-tempo nil t) ;; 加载 `org-tempo`。
          (org-tempo-complete-tag))) ;; 完成标签。
      (when mod (insert mod) (forward-line)) ;; 如果有修改字符串，插入并向前移动一行。
      (when text (insert text)))) ;; 如果有原始文本，插入它。

  ;; 为了加快启动速度，不放在 init 部分。
  (setq org-modules nil                 ; 更快的加载速度。
    org-directory centaur-org-directory ;; 设置 Org 目录。
    org-capture-templates ;; Org 捕获模板。
    `(("i" "Idea" entry (file ,(concat org-directory "/idea.org"))
        "* %^{Title} %?\n%U\n%a\n") ;; 想法模板。
       ("t" "Todo" entry (file ,(concat org-directory "/gtd.org"))
         "* TODO %^{任务标题}\n  SCHEDULED: %^t\n  :PROPERTIES:\n  :CREATED: %U\n  :CLOCKSUM: 0:00\n  :END:\n  - 任务描述...\n  %?" :clock-in t :clock-resume t) ;; 待办事项模板，带时钟记录。dale
       ("n" "Note" entry (file ,(concat org-directory "/note.org"))
         "* %? :NOTE:\n%U\n%a\n" :clock-in t :clock-resume t) ;; 笔记模板，带时钟记录。
       ("j" "Journal" entry (file+olp+datetree
                              ,(concat org-directory "/journal.org"))
         "* %^{Title} %?\n%U\n%a\n" :clock-in t :clock-resume t) ;; 日记模板，带日期树和时钟记录。
	   ("b" "Book" entry (file+olp+datetree
                           ,(concat org-directory "/book.org"))
	     "* Topic: %^{Description}  %^g %? Added: %U")) ;; 书籍模板。

    org-todo-keywords ;; Org 待办关键字。
    '((sequence "TODO(t)" "DOING(i)" "HANGUP(h)" "|" "DONE(d)" "CANCEL(c)") ;; 待办序列。
       (sequence "⚑(T)" "🏴(I)" "❓(H)" "|" "✔(D)" "✘(C)")) ;; 待办序列的 Unicode 符号表示。
    org-todo-keyword-faces '(("HANGUP" . warning) ;; 待办关键字 `HANGUP` 的字体颜色为警告。
                              ("❓" . warning)) ;; 待办关键字 `❓` 的字体颜色为警告。
    org-priority-faces '((?A . error) ;; 优先级 A 的字体颜色为错误。
                          (?B . warning) ;; 优先级 B 的字体颜色为警告。
                          (?C . success)) ;; 优先级 C 的字体颜色为成功。

    ;; 议程样式。
    org-agenda-files (list centaur-org-directory) ;; 议程文件列表。
    org-agenda-block-separator ?─ ;; 议程块分隔符。
    org-agenda-time-grid ;; 议程时间网格。
    '((daily today require-timed) ;; 每日，今天，需要计时。
       (800 1000 1200 1400 1600 1800 2000) ;; 时间点。
       " ┄┄┄┄┄ " "┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄") ;; 时间网格的显示字符串。
    org-agenda-current-time-string ;; 议程当前时间字符串。
    "⭠ now ─────────────────────────────────────────────────"

    org-tags-column -80 ;; Org 标签列位置。
    org-log-done 'time ;; 完成日志记录时间。
    org-catch-invisible-edits 'smart ;; 智能捕获不可见编辑。
    org-startup-indented t ;; 启动时缩进。
    org-ellipsis (if (char-displayable-p ?⏷) "\t⏷" nil) ;; 省略号显示。
    org-pretty-entities nil ;; 不使用漂亮的实体。
    org-hide-emphasis-markers t) ;; 隐藏强调标记。

  ;; 添加新模板。
  (add-to-list 'org-structure-template-alist '("n" . "note"))

  ;; 如果可能，使用嵌入式 webkit 浏览器。
  (when (xwidget-workable-p)
    (push '("\\.\\(x?html?\\|pdf\\)\\'" ;; 匹配 HTML/PDF 文件。
             .
             (lambda (file _link)
               (centaur-webkit-browse-url (concat "file://" file) t))) ;; 使用 `centaur-webkit-browse-url` 浏览本地文件。
      org-file-apps)) ;; 将此函数添加到 `org-file-apps`。

  ;; 添加 md/gfm 后端。
  (add-to-list 'org-export-backends 'md) ;; 添加 Markdown 导出后端。
  (use-package ox-gfm
    :init (add-to-list 'org-export-backends 'gfm)) ;; 添加 GitHub Flavored Markdown 导出后端。

  ;; 美化 UI。
  (use-package org-modern
    :hook ((org-mode . org-modern-mode) ;; 在 Org 模式中启用 `org-modern-mode`。
            (org-agenda-finalize . org-modern-agenda) ;; 议程最终化时启用 `org-modern-agenda`。
            (org-modern-mode . (lambda ()
                                 "Adapt `org-modern-mode'." ;; 适应 `org-modern-mode`。
                                 ;; 禁用 Prettify Symbols mode。
                                 (setq prettify-symbols-alist nil)
                                 (prettify-symbols-mode -1)))))

  ;; Babel。
  (setq org-confirm-babel-evaluate nil ;; 禁用 Babel 评估确认。
    org-src-fontify-natively t ;; 原生字体化源代码块。
    org-src-tab-acts-natively t) ;; 源代码块中的 Tab 键行为原生。

  ;; Org Babel 语言列表。
  (defconst load-language-alist
    '((emacs-lisp . t)
       (perl       . t)
       (python     . t)
       (ruby       . t)
       (js         . t)
       (css        . t)
       (sass       . t)
       (C          . t)
       (java       . t)
       (shell      . t)
       (plantuml   . t))
    "Alist of org ob languages.") ;; Org Babel 语言的关联列表。

  ;; 添加 Go 语言支持。
  (use-package ob-go
    :init (cl-pushnew '(go . t) load-language-alist))

  ;; 添加 PowerShell 语言支持。
  (use-package ob-powershell
    :init (cl-pushnew '(powershell . t) load-language-alist))

  ;; 添加 Rust 语言支持。
  (use-package ob-rust
    :init (cl-pushnew '(rust . t) load-language-alist))

  ;; 安装：npm install -g @mermaid-js/mermaid-cli
  ;; 添加 Mermaid 语言支持。
  (use-package ob-mermaid
    :init (cl-pushnew '(mermaid . t) load-language-alist))

  ;; 加载 Org Babel 语言。
  (org-babel-do-load-languages 'org-babel-load-languages
    load-language-alist)

  ;; 增强粘贴功能。
  (use-package org-rich-yank
    :bind (:map org-mode-map
            ("C-M-y" . org-rich-yank)))

  ;; 目录。
  (use-package toc-org
    :hook (org-mode . toc-org-mode)) ;; 在 Org 模式中启用 `toc-org-mode`。

  ;; 导出 text/html MIME 电子邮件。
  (use-package org-mime
    :bind (:map message-mode-map
            ("C-c M-o" . org-mime-htmlize) ;; 在 message 模式中 HTML 化。
            :map org-mode-map
            ("C-c M-o" . org-mime-org-buffer-htmlize))) ;; 在 Org 模式中 HTML 化缓冲区。

  ;; 自动切换 Org LaTeX 片段。
  (use-package org-fragtog
    :diminish ;; 减少模式指示。
    :hook (org-mode . org-fragtog-mode)) ;; 在 Org 模式中启用 `org-fragtog-mode`。

  ;; 预览。
  (use-package org-preview-html
    :diminish ;; 减少模式指示。
    :bind (:map org-mode-map
            ("C-c C-h" . org-preview-html-mode)) ;; 绑定 C-c C-h 到 `org-preview-html-mode`。
    :init (when (xwidget-workable-p) ;; 如果 xwidget 可用。
            (setq org-preview-html-viewer 'xwidget))) ;; 设置 HTML 预览器为 xwidget。

  ;; 演示。
  (use-package org-tree-slide
    :diminish ;; 减少模式指示。
    :functions (org-display-inline-images ;; 显示行内图片。
                 org-remove-inline-images) ;; 移除行内图片。
    :bind (:map org-mode-map
            ("s-<f7>" . org-tree-slide-mode) ;; 绑定 Shift-F7 到 `org-tree-slide-mode`。
            :map org-tree-slide-mode-map ;; 针对 `org-tree-slide-mode-map` 的键绑定。
            ("<left>" . org-tree-slide-move-previous-tree) ;; 左箭头移动到上一个树。
            ("<right>" . org-tree-slide-move-next-tree) ;; 右箭头移动到下一个树。
            ("S-SPC" . org-tree-slide-move-previous-tree) ;; Shift-Space 移动到上一个树。
            ("SPC" . org-tree-slide-move-next-tree)) ;; Space 移动到下一个树。
    :hook ((org-tree-slide-play . (lambda () ;; 播放幻灯片时。
                                    (text-scale-increase 4) ;; 增加文本大小。
                                    (org-display-inline-images) ;; 显示行内图片。
                                    (read-only-mode 1))) ;; 启用只读模式。
            (org-tree-slide-stop . (lambda () ;; 停止幻灯片时。
                                     (text-scale-increase 0) ;; 恢复文本大小。
                                     (org-remove-inline-images) ;; 移除行内图片。
                                     (read-only-mode -1)))) ;; 禁用只读模式。
    :init (setq org-tree-slide-header nil ;; 不显示头部。
            org-tree-slide-slide-in-effect t ;; 启用幻灯片进入效果。
            org-tree-slide-heading-emphasis nil ;; 禁用标题强调。
            org-tree-slide-cursor-init t ;; 初始化光标。
            org-tree-slide-modeline-display 'outside ;; 模式行显示在外部。
            org-tree-slide-skip-done nil ;; 不跳过已完成项。
            org-tree-slide-skip-comments t ;; 跳过注释。
            org-tree-slide-skip-outline-level 3)) ;; 跳过大纲级别 3。

  ;; 番茄工作法。
  (use-package org-pomodoro
    :custom-face
    (org-pomodoro-mode-line ((t (:inherit warning)))) ;; 番茄模式行警告。
    (org-pomodoro-mode-line-overtime ((t (:inherit error)))) ;; 番茄模式行超时错误。
    (org-pomodoro-mode-line-break ((t (:inherit success)))) ;; 番茄模式行休息成功。
    :bind (:map org-mode-map
            ("C-c C-x m" . org-pomodoro)) ;; 在 Org 模式中绑定 C-c C-x m 到 `org-pomodoro`。
    :init
    (with-eval-after-load 'org-agenda
      (bind-keys :map org-agenda-mode-map ;; 在 Org 议程模式中绑定键。
        ("K" . org-pomodoro) ;; 绑定 K 到 `org-pomodoro`。
        ("C-c C-x m" . org-pomodoro))))) ;; 绑定 C-c C-x m 到 `org-pomodoro`。

;; Roam (知识管理系统)。
(when (and (fboundp 'sqlite-available-p) (sqlite-available-p)) ;; 仅当 `sqlite-available-p` 函数存在且 SQLite 可用时加载。
  (use-package org-roam
    :diminish ;; 减少模式指示。
    :functions centaur-browse-url org-roam-db-autosync-enable ;; 声明函数。
    :defines org-roam-graph-viewer ;; 声明变量。
    :bind (("C-c n l" . org-roam-buffer-toggle) ;; 绑定 C-c n l 切换 Org Roam 缓冲区。
            ("C-c n f" . org-roam-node-find) ;; 绑定 C-c n f 查找 Org Roam 节点。
            ("C-c n g" . org-roam-graph) ;; 绑定 C-c n g 查看 Org Roam 图。
            ("C-c n i" . org-roam-node-insert) ;; 绑定 C-c n i 插入 Org Roam 节点。
            ("C-c n c" . org-roam-capture) ;; 绑定 C-c n c 捕获 Org Roam 节点。
            ("C-c n j" . org-roam-dailies-capture-today)) ;; 绑定 C-c n j 捕获今天的日常。
    :init
    (setq org-roam-directory (file-truename centaur-org-directory) ;; 设置 Org Roam 目录。
      org-roam-node-display-template (concat "${title:*} " (propertize "${tags:10}" 'face 'org-tag)) ;; 设置节点显示模板。
      org-roam-graph-viewer #'centaur-browse-url) ;; 设置图表查看器。
    :config
    (unless (file-exists-p org-roam-directory) ;; 如果 Org Roam 目录不存在。
      (make-directory org-roam-directory)) ;; 创建目录。
    (add-to-list 'org-agenda-files (format "%s/%s" org-roam-directory "roam")) ;; 将 Roam 目录添加到 Org 议程文件。

    (org-roam-db-autosync-enable)) ;; 启用 Org Roam 数据库自动同步。

  ;; Org Roam UI。
  (use-package org-roam-ui
    :bind ("C-c n u" . org-roam-ui-mode) ;; 绑定 C-c n u 切换 Org Roam UI 模式。
    :init (setq org-roam-ui-browser-function #'centaur-browse-url))) ;; 设置 Org Roam UI 浏览器函数。

(provide 'init-org)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;; init-org.el ends here
