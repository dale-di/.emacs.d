;; init-edit.el --- Initialize editing configurations.	-*- lexical-binding: t -*-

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
;; 编辑配置。
;;
;; 本文件包含各种 Emacs 编辑配置，包括矩形编辑、自动刷新、URL 浏览、
;; 智能跳转、激进缩进、多光标、拼写检查、撤销历史、代码折叠和剪贴板集成等设置。
;;

;;; Code:

;; `delsel` 包: 如果插入，则删除选定内容。
;; 这使得在选定区域上输入时会替换该区域，而不是插入字符。
(use-package delsel
  :ensure nil                 ;; 不尝试安装此包，假设它已内置或以其他方式管理。
  :hook (after-init . delete-selection-mode)) ;; 在 Emacs 初始化后启用 `delete-selection-mode`。

;; `rect` 包: 矩形编辑操作。
;; 提供处理文本矩形区域的命令。
(use-package rect
  :ensure nil                 ;; 不尝试安装此包。
  :bind (:map text-mode-map    ;; 针对 `text-mode` 的键绑定。
          ("<C-return>" . rect-hydra/body) ;; C-Return 在文本模式中激活矩形 hydra。
          :map prog-mode-map    ;; 针对 `prog-mode` 的键绑定。
          ("<C-return>" . rect-hydra/body)) ;; C-Return 在编程模式中激活矩形 hydra。
  :init
  ;; 初始化 `rect` 包的设置。
  (with-eval-after-load 'org
    ;; 在 `org` 模式加载后，在 `org-mode-map` 中将 <s-return> 绑定到 `rect-hydra/body`。
    (bind-key "<s-return>" #'rect-hydra/body org-mode-map))
  (with-eval-after-load 'wgrep
    ;; 在 `wgrep` 模式加载后，在 `wgrep-mode-map` 中将 C-Return 绑定到 `rect-hydra/body`。
    (bind-key "<C-return>" #'rect-hydra/body wgrep-mode-map))
  (with-eval-after-load 'wdired
    ;; 在 `wdired` 模式加载后，在 `wdired-mode-map` 中将 C-Return 绑定到 `rect-hydra/body`。
    (bind-key "<C-return>" #'rect-hydra/body wdired-mode-map))
  :pretty-hydra
  ;; 为矩形操作定义一个漂亮的 hydra 菜单。
  ((:title (pretty-hydra-title "Rectangle" 'mdicon "nf-md-border_all") ;; hydra 菜单的标题。
     :color amaranth :body-pre (rectangle-mark-mode) :post (deactivate-mark) :quit-key ("q" "C-g")) ;; 样式和动作。
    ("Move"                                  ;; 移动命令部分。
      (("h" backward-char "←")                ;; 左移。
        ("j" next-line "↓")                    ;; 下移。
        ("k" previous-line "↑")                ;; 上移。
        ("l" forward-char "→"))                ;; 右移。
      "Action"                                ;; 矩形操作部分。
      (("w" copy-rectangle-as-kill "copy")    ;; 复制矩形到 kill ring。(C-x r M-w)
        ("y" yank-rectangle "yank")            ;; 粘贴矩形。(C-x r y)
        ("t" string-rectangle "string")        ;; 用字符串替换矩形。(C-x r t)
        ("d" kill-rectangle "kill")            ;; 杀死（删除）矩形。(C-x r d)
        ("c" clear-rectangle "clear")          ;; 清除矩形。(C-x r c)
        ("o" open-rectangle "open"))           ;; 在矩形中打开空间。(C-x r o)
      "Misc"                                  ;; 其他命令部分。
      (("N" rectangle-number-lines "number lines")        ;; 矩形中行号。(C-x r N)
        ("e" rectangle-exchange-point-and-mark "exchange") ;; 交换矩形的点和标记。(C-x C-x)
        ("u" undo "undo")                      ;; 撤销上一个动作。
        ("r" (if (region-active-p)             ;; 重置矩形标记。
               (deactivate-mark)
               (rectangle-mark-mode 1))
          "reset"))))
)
  ;; `autorevert` 包: 自动重新加载被外部程序修改的文件。
  (use-package autorevert
    :ensure nil                 ;; 不尝试安装此包。
    :diminish                   ;; 减少模式行中次要模式的指示。
    :hook (after-init . global-auto-revert-mode)) ;; 在初始化后启用 `global-auto-revert-mode`。

  ;; `browse-url` 包: 将 URL 传递给 WWW 浏览器。
  (use-package browse-url
    :ensure nil                 ;; 不尝试安装此包。
    :defines dired-mode-map     ;; 声明 `dired-mode-map` 为外部定义。
    :bind (("C-c C-z ." . browse-url-at-point)  ;; 浏览光标处的 URL。
            ("C-c C-z b" . browse-url-of-buffer) ;; 浏览当前缓冲区的 URL。
            ("C-c C-z r" . browse-url-of-region) ;; 浏览选定区域的 URL。
            ("C-c C-z u" . browse-url)           ;; 提示输入 URL 进行浏览。
            ("C-c C-z e" . browse-url-emacs)     ;; 使用 Emacs 内部浏览器浏览 URL。
            ("C-c C-z v" . browse-url-of-file))  ;; 浏览当前文件的 URL。
    :init
    ;; 初始化 `browse-url` 的设置。
    (with-eval-after-load 'dired
      ;; 在 `dired` 加载后，在 `dired-mode-map` 中将 C-c C-z f 绑定到 `browse-url-of-file`。
      (bind-key "C-c C-z f" #'browse-url-of-file dired-mode-map))

    ;; 针对 WSL (Windows Subsystem for Linux) 的配置。
    (let ((cmd-exe "/mnt/c/Windows/System32/cmd.exe") ;; WSL 中 cmd.exe 的路径。
           (cmd-args '("/c" "start")))              ;; cmd.exe 用于打开 URL 的参数。
      (when (file-exists-p cmd-exe)                ;; 如果 cmd.exe 存在。
        (setq browse-url-generic-program  cmd-exe    ;; 设置通用浏览器程序。
          browse-url-generic-args     cmd-args   ;; 设置通用浏览器参数。
          browse-url-browser-function 'browse-url-generic) ;; 使用通用函数进行浏览。
        (when (daemonp)                            ;; 如果 Emacs 作为守护进程运行。
          (advice-add #'browse-url :override #'browse-url-generic))))) ;; 为守护进程覆盖 `browse-url`。

  ;; `goto-addr` 包: 点击浏览 URL 或发送到电子邮件地址。
  (use-package goto-addr
    :ensure nil                 ;; 不尝试安装此包。
    :hook ((text-mode . goto-address-mode)  ;; 在文本模式中启用 `goto-address-mode`。
            (prog-mode . goto-address-prog-mode))) ;; 在编程模式中启用 `goto-address-prog-mode`。

  ;; `avy` 包: 在 Emacs 中树状跳转。
  ;; 提供对可见文本的快速跳转。
  (use-package avy
    :bind (("C-:"   . avy-goto-char)       ;; 跳转到字符。
            ("C-'"   . avy-goto-char-2)     ;; 跳转到一对字符。
            ("M-g l" . avy-goto-line)       ;; 跳转到行。
            ("M-g w" . avy-goto-word-1)     ;; 跳转到单词开头。
            ("M-g e" . avy-goto-word-0))    ;; 跳转到单词末尾。
    :hook (after-init . avy-setup-default) ;; 在初始化后设置默认 avy 配置。
    :config (setq avy-all-windows nil       ;; 不在所有窗口中显示候选项。
              avy-all-windows-alt t     ;; 对所有窗口使用备选项。
              avy-background t          ;; 在后台显示候选项。
              avy-style 'pre))          ;; Avy 样式：'pre 会突出显示目标之前的文本。

  ;; `avy-zap` 包: 杀死点和字符 CHAR 之间的文本。
  ;; 使用 zapping（杀死）功能扩展 `avy`。
  (use-package avy-zap
    :bind (("M-z" . avy-zap-to-char-dwim)    ;; 杀死直到一个字符（尽力而为）。
            ("M-Z" . avy-zap-up-to-char-dwim))) ;; 杀死直到一个字符，包括字符本身。

  ;; `link-hint` 包: 快速跟踪链接。
  (use-package link-hint
    :bind (("M-o" . link-hint-open-link)     ;; 打开光标处的链接。
            ("C-c l o" . link-hint-open-link) ;; 另一种打开链接的绑定。
            ("C-c l c" . link-hint-copy-link)) ;; 复制光标处的链接。
    :init
    (with-eval-after-load 'embark
      ;; 在 `embark` 加载后，设置 `link-hint-action-fallback-commands`。
      (setq link-hint-action-fallback-commands
        (list :open (lambda ()
                      (condition-case _
                        (progn
                          (embark-dwim) ;; 使用 `embark-dwim` 作为打开链接的后备。
                          t)
                        (error
                          nil)))))))

  ;; `ace-pinyin` 包: 跳转到中文字符。
  (use-package ace-pinyin
    :diminish                   ;; 减少次要模式指示。
    :hook (after-init . ace-pinyin-global-mode)) ;; 在初始化后启用 `ace-pinyin-global-mode`。

  ;; `aggressive-indent` 包: 积极地保持代码始终缩进的次要模式。
  (use-package aggressive-indent
    :diminish                   ;; 减少次要模式指示。
    :hook ((after-init . global-aggressive-indent-mode) ;; 在初始化后全局启用。
            ;; 注意: 由于性能问题，在大文件中禁用。
            ;; https://github.com/Malabarba/aggressive-indent-mode/issues/73
            (find-file . (lambda ()
                           (when (too-long-file-p) ;; 如果文件过长。
                             (aggressive-indent-mode -1))))) ;; 禁用 `aggressive-indent-mode`。
    :config
    ;; 在某些模式中禁用。
    (dolist (mode '(gitconfig-mode
                     asm-mode web-mode html-mode
                     css-mode css-ts-mode
                     go-mode go-ts-mode
                     python-ts-mode yaml-ts-mode
                     scala-mode
                     shell-mode term-mode vterm-mode
                     prolog-inferior-mode))
      (add-to-list 'aggressive-indent-excluded-modes mode)) ;; 将模式添加到排除列表。

    ;; 在某些命令中禁用。
    (add-to-list 'aggressive-indent-protected-commands #'delete-trailing-whitespace t) ;; 保护 `delete-trailing-whitespace`。

    ;; 在 C/C++/C#/Java/Go/Swift 中稍微不那么激进。
    (add-to-list 'aggressive-indent-dont-indent-if
      '(and (derived-mode-p 'c-mode 'c++-mode 'csharp-mode
              'java-mode 'go-mode 'swift-mode)
         (null (string-match "\\([;{}]\\|\\b\\(if\\|for\\|while\\)\\b\\)"
                 (thing-at-point 'line))))))

  ;; `anzu` 包: 搜索时在模式行中显示匹配数。
  (use-package anzu
    :diminish                   ;; 减少次要模式指示。
    :bind (([remap query-replace] . anzu-query-replace) ;; 重新映射 `query-replace`。
            ([remap query-replace-regexp] . anzu-query-replace-regexp) ;; 重新映射 `query-replace-regexp`。
            :map isearch-mode-map                          ;; 针对 `isearch-mode` 的键绑定。
            ([remap isearch-query-replace] . anzu-isearch-query-replace) ;; 重新映射 `isearch-query-replace`。
            ([remap isearch-query-replace-regexp] . anzu-isearch-query-replace-regexp)) ;; 重新映射 `isearch-query-replace-regexp`。
    :hook (after-init . global-anzu-mode)) ;; 在初始化后启用 `global-anzu-mode`。

  ;; `beginend` 包: 为某些模式重新定义 M-< 和 M->。
  (use-package beginend
    :diminish beginend-global-mode ;; 减少 `beginend-global-mode`。
    :hook (after-init . beginend-global-mode) ;; 在初始化后全局启用。
    :config (mapc (lambda (pair)
                    (diminish (cdr pair))) ;; 减少 `beginend-modes` 中的每个模式。
              beginend-modes))

  ;; `drag-stuff` 包: 拖动内容（行、单词、区域等）。
  (use-package drag-stuff
    :diminish                   ;; 减少次要模式指示。
    :autoload drag-stuff-define-keys ;; 自动加载 `drag-stuff-define-keys`。
    :hook (after-init . drag-stuff-global-mode) ;; 在初始化后全局启用。
    :config
    (add-to-list 'drag-stuff-except-modes 'org-mode) ;; 将 `org-mode` 从 drag-stuff 中排除。
    (drag-stuff-define-keys))   ;; 为 drag-stuff 定义默认键绑定。

  ;; `ediff` 包: 一个全面的 diff & patch 可视化界面。
  (use-package ediff
    :ensure nil                 ;; 不尝试安装此包。
    :hook(;; show org ediffs unfolded
           (ediff-prepare-buffer . outline-show-all) ;; 准备 ediff 缓冲区时显示所有大纲。
           ;; restore window layout when done
           (ediff-quit . winner-undo)) ;; 退出 ediff 时撤销窗口配置。
    :config
    (setq ediff-window-setup-function 'ediff-setup-windows-plain ;; 设置 ediff 窗口设置函数。
      ediff-split-window-function 'split-window-horizontally ;; 水平拆分窗口进行 diff。
      ediff-merge-split-window-function 'split-window-horizontally)) ;; 水平拆分窗口进行合并。

  ;; `elec-pair` 包: 自动括号配对。
  (use-package elec-pair
    :ensure nil                 ;; 不尝试安装此包。
    :hook (after-init . electric-pair-mode) ;; 在初始化后启用 `electric-pair-mode`。
    :init (setq electric-pair-inhibit-predicate 'electric-pair-conservative-inhibit)) ;; 设置抑制谓词。

  ;; `ialign` 包: 可视化 `align-regexp`。
  (use-package ialign)

  ;; `iedit` 包: 同时编辑多个区域。
  (use-package iedit
    :defines desktop-minor-mode-table ;; 声明 `desktop-minor-mode-table` 为外部定义。
    :bind (("C-;" . iedit-mode)             ;; 进入 `iedit-mode`。
            ("C-x r RET" . iedit-rectangle-mode) ;; 进入 `iedit-rectangle-mode`。
            :map isearch-mode-map ("C-;" . iedit-mode-from-isearch) ;; 从 isearch 进入 `iedit-mode`。
            :map esc-map ("C-;" . iedit-execute-last-modification) ;; 执行最后一次 iedit 修改。
            :map help-map ("C-;" . iedit-mode-toggle-on-function)) ;; 在函数上切换 iedit 模式。
    :config
    ;; 避免在桌面恢复时恢复 `iedit-mode`。
    (with-eval-after-load 'desktop
      (add-to-list 'desktop-minor-mode-table
        '(iedit-mode nil))))

  ;; `expand-region` 包: 按语义单元增加选定区域。
  (use-package expand-region
    :bind ("C-=" . er/expand-region) ;; 将 C-= 绑定到 `er/expand-region`。
    :config
    (when (centaur-treesit-available-p) ;; 如果 tree-sitter 可用。
      (defun treesit-mark-bigger-node ()
        "使用 tree-sitter 标记区域。"
        (let* ((root (treesit-buffer-root-node)) ;; 获取 tree-sitter 解析树的根节点。
                (node (treesit-node-descendant-for-range root (region-beginning) (region-end))) ;; 获取当前区域的节点。
                (node-start (treesit-node-start node)) ;; 节点的开始。
                (node-end (treesit-node-end node)))     ;; 节点的结束。
          ;; 节点与区域完全匹配。尝试其父节点。
          (when (and (= (region-beginning) node-start) (= (region-end) node-end))
            (when-let* ((node (treesit-node-parent node))) ;; 如果节点与区域大小相同，则尝试其父节点。
              (setq node-start (treesit-node-start node)
                node-end (treesit-node-end node))))
          (set-mark node-end)      ;; 将标记设置到节点的末尾。
          (goto-char node-start))) ;; 将点移动到节点的开头。
      (add-to-list 'er/try-expand-list 'treesit-mark-bigger-node))) ;; 将 `treesit-mark-bigger-node` 添加到展开区域列表。

  ;; `multiple-cursors` 包: 多光标。
  (use-package multiple-cursors
    :bind (("C-c m" . multiple-cursors-hydra/body) ;; 激活多光标 hydra。
            ("C-S-c C-S-c"   . mc/edit-lines)       ;; 编辑多行。
            ("C->"           . mc/mark-next-like-this) ;; 标记下一个文本出现。
            ("C-<"           . mc/mark-previous-like-this) ;; 标记上一个文本出现。
            ("C-c C-<"       . mc/mark-all-like-this)      ;; 标记所有文本出现。
            ("C-M->"         . mc/skip-to-next-like-this)  ;; 跳到下一个出现。
            ("C-M-<"         . mc/skip-to-previous-like-this) ;; 跳到上一个出现。
            ("s-<mouse-1>"   . mc/add-cursor-on-click)     ;; 按住 Shift 点击添加光标。
            ("C-S-<mouse-1>" . mc/add-cursor-on-click)     ;; 按住 C-S 点击添加光标。
            :map mc/keymap
            ("C-|" . mc/vertical-align-with-space)) ;; 用空格垂直对齐。
    :pretty-hydra
    ;; 为多光标定义一个漂亮的 hydra 菜单。
    ((:title (pretty-hydra-title "Multiple Cursors" 'mdicon "nf-md-cursor_move") ;; hydra 的标题。
       :color amaranth :quit-key ("q" "C-g")) ;; 样式和退出键。
      ("Up"                                  ;; 向上移动光标部分。
	    (("p" mc/mark-previous-like-this "prev")  ;; 标记上一个。
	      ("P" mc/skip-to-previous-like-this "skip") ;; 跳到上一个。
	      ("M-p" mc/unmark-previous-like-this "unmark") ;; 取消标记上一个。
	      ("|" mc/vertical-align "align with input CHAR")) ;; 用输入字符垂直对齐。
        "Down"                                  ;; 向下移动光标部分。
        (("n" mc/mark-next-like-this "next")    ;; 标记下一个。
	      ("N" mc/skip-to-next-like-this "skip") ;; 跳到下一个。
	      ("M-n" mc/unmark-next-like-this "unmark")) ;; 取消标记下一个。
        "Misc"                                  ;; 其他命令部分。
        (("l" mc/edit-lines "edit lines" :exit t) ;; 编辑行（退出 hydra）。
	      ("a" mc/mark-all-like-this "mark all" :exit t) ;; 标记所有（退出 hydra）。
	      ("s" mc/mark-all-in-region-regexp "search" :exit t) ;; 搜索并标记区域内所有（退出 hydra）。
          ("<mouse-1>" mc/add-cursor-on-click "click")) ;; 点击添加光标。
        "% 2(mc/num-cursors) cursor%s(if (> (mc/num-cursors) 1) \"s\" \"\")" ;; 显示光标计数。
	    (("0" mc/insert-numbers "insert numbers" :exit t) ;; 插入数字（退出 hydra）。
	      ("A" mc/insert-letters "insert letters" :exit t))))) ;; 插入字母（退出 hydra）。

  ;; `smart-region` 包: 智能选择区域、矩形、多光标。
  (use-package smart-region
    :hook (after-init . smart-region-on)) ;; 在初始化后启用 `smart-region-on`。

  ;; `flyspell` 包: 即时拼写检查器。
  (use-package flyspell
    :ensure nil                 ;; 不尝试安装此包。
    :diminish                   ;; 减少次要模式指示。
    :if (executable-find "aspell") ;; 仅当找到 `aspell` 可执行文件时才加载。
    :hook (((text-mode outline-mode) . flyspell-mode) ;; 在文本和大纲模式中启用 `flyspell-mode`。
            ;; (prog-mode . flyspell-prog-mode) ;; 可选地在编程模式中启用 `flyspell-prog-mode`。
            (flyspell-mode . (lambda ()
                               (dolist (key '("C-;" "C-," "C.")) ;; 在 `flyspell-mode-map` 中解除某些键的绑定。
                                 (unbind-key key flyspell-mode-map)))))
    :init (setq flyspell-issue-message-flag nil ;; 不为每个拼写检查问题显示消息。
            ispell-program-name "aspell"    ;; 将 ispell 程序设置为 aspell。
            ispell-extra-args '("--sug-mode=ultra" "--lang=en_US" "--run-together"))) ;; aspell 的额外参数。

  ;; `hungry-delete` 包: 贪婪删除。
  ;; 删除光标周围的所有空白字符。
  (use-package hungry-delete
    :diminish                   ;; 减少次要模式指示。
    :hook (after-init . global-hungry-delete-mode) ;; 在初始化后全局启用。
    :init (setq hungry-delete-chars-to-skip " \t\f\v" ;; 贪婪删除要跳过的字符。
            hungry-delete-except-modes
            '(help-mode minibuffer-mode minibuffer-inactive-mode calc-mode))) ;; 贪婪删除要排除的模式。

  ;; `mwim` 包: 移动到行或代码的开头/结尾。
  ;; “移动到我所指的地方”
  (use-package mwim
    :bind (([remap move-beginning-of-line] . mwim-beginning) ;; 重新映射 `move-beginning-of-line`。
            ([remap move-end-of-line] . mwim-end)))       ;; 重新映射 `move-end-of-line`。

  ;; `vundo` 包: 将撤销历史视为一棵树。
  (use-package vundo
    :bind ("C-x u" . vundo)     ;; 将 C-x u 绑定到 `vundo`。
    :config (setq vundo-glyph-alist vundo-unicode-symbols)) ;; 为 vundo 树使用 Unicode 符号。

  ;; `goto-chg` 包: 跳转到上次更改。
  (use-package goto-chg
    :bind ("C-," . goto-last-change)) ;; 将 C-, 绑定到 `goto-last-change`。

  ;; `subword` 包: 处理命名法中大写子单词。
  (use-package subword
    :ensure nil                 ;; 不尝试安装此包。
    :diminish                   ;; 减少次要模式指示。
    :hook ((prog-mode . subword-mode)     ;; 在编程模式中启用 `subword-mode`。
            (minibuffer-setup . subword-mode))) ;; 在 minibuffer 设置期间启用 `subword-mode`。

  ;; `hideshow` 包: 灵活的文本折叠。
  (use-package hideshow
    :ensure nil                 ;; 不尝试安装此包。
    :diminish hs-minor-mode     ;; 减少 `hs-minor-mode`。
    :pretty-hydra
    ;; 为 hideshow 定义一个漂亮的 hydra 菜单。
    ((:title (pretty-hydra-title "HideShow" 'octicon "nf-oct-fold") ;; hydra 的标题。
       :color amaranth :quit-key ("q" "C-g")) ;; 样式和退出键。
      ("Fold"                                  ;; 折叠命令部分。
        (("t" hs-toggle-all "toggle all")       ;; 切换所有隐藏块。
          ("a" hs-show-all "show all")           ;; 显示所有隐藏块。
          ("i" hs-hide-all "hide all")           ;; 隐藏所有块。
          ("g" hs-toggle-hiding "toggle hiding") ;; 切换光标处的隐藏。
          ("c" hs-cycle "cycle block")           ;; 循环块可见性。
          ("s" hs-show-block "show block")       ;; 显示光标处的块。
          ("h" hs-hide-block "hide block")       ;; 隐藏光标处的块。
          ("l" hs-hide-level "hide level"))      ;; 隐藏特定级别的块。
        "Move"                                  ;; 移动命令部分。
        (("C-a" mwim-beginning-of-code-or-line "⭰") ;; 移动到行或代码的开头。
          ("C-e" mwim-end-of-code-or-line "⭲")     ;; 移动到行或代码的结尾。
          ("C-b" backward-char "←")              ;; 光标后退一个字符。
          ("C-n" next-line "↓")                  ;; 移动到下一行。
          ("C-p" previous-line "↑")              ;; 移动到上一行。
          ("C-f" forward-char "→")               ;; 光标前进一个字符。
          ("C-v" pager-page-down "↘")            ;; 向下翻页。
          ("M-v" pager-page-up "↖")              ;; 向上翻页。
          ("M-<" beginning-of-buffer "⭶")        ;; 缓冲区开头。
          ("M->" end-of-buffer "⭸"))))           ;; 缓冲区结尾。
    :bind (:map hs-minor-mode-map             ;; 针对 `hs-minor-mode` 的键绑定。
            ("C-~" . hideshow-hydra/body)      ;; 激活 hideshow hydra。
            ("C-S-<escape>" . hideshow-hydra/body)) ;; 另一种激活 hideshow hydra 的绑定。
    :hook (prog-mode . hs-minor-mode)         ;; 在编程模式中启用 `hs-minor-mode`。
    :config
    ;; 更多功能（hideshow 的自定义函数）。
    ;; @see https://karthinks.com/software/simple-folding-with-hideshow/
    (defun hs-cycle (&optional level)
      "循环隐藏/显示当前级别的块。"
      (interactive "p")
      (let (message-log-max
             (inhibit-message t))
        (if (= level 1)
          (pcase last-command
            ('hs-cycle
              (hs-hide-level 1)
              (setq this-command 'hs-cycle-children))
            ('hs-cycle-children
              (save-excursion (hs-show-block))
              (setq this-command 'hs-cycle-subtree))
            ('hs-cycle-subtree
              (hs-hide-block))
            (_
              (if (not (hs-already-hidden-p))
               (hs-hide-block)
               (hs-hide-level 1)
               (setq this-command 'hs-cycle-children))))
          (hs-hide-level level)
          (setq this-command 'hs-hide-level))))

    (defun hs-toggle-all ()
      "切换隐藏/显示所有。"
      (interactive)
      (pcase last-command
        ('hs-toggle-all
          (save-excursion (hs-show-all))
          (setq this-command 'hs-global-show))
        (_ (hs-hide-all))))

    ;; 隐藏代码时显示行数。
    (defun hs-display-code-line-counts (ov)
      "隐藏代码时显示行数。"
      (when (eq 'code (overlay-get ov 'hs))
        (overlay-put ov 'display
          (concat
            " "
            (propertize
              (if (char-displayable-p ?⏷) "⏷" "...") ;; 显示箭头或 "..."
              'face 'shadow)
            (propertize
              (format " (%d lines)"
                (count-lines (overlay-start ov)
                  (overlay-end ov)))
              'face '(:inherit shadow :height 0.8))
            " "))))
    (setq hs-set-up-overlay #'hs-display-code-line-counts)) ;; 设置用于设置覆盖的函数。

  ;; `xclip` 包: 从文本终端复制粘贴 GUI 剪贴板。
  (unless sys/win32p                   ;; 仅在非 Windows 系统上加载。
    (use-package xclip
      :hook (after-init . xclip-mode)  ;; 在初始化后启用 `xclip-mode`。
      :config
      ;; HACK: 修复 WSL 中 xclip-mode 的 bug。
      (when (eq xclip-method 'powershell) ;; 如果 xclip 方法是 powershell。
        (setq xclip-program "powershell.exe")) ;; 将 xclip 程序设置为 powershell.exe。

      ;; @see https://github.com/microsoft/wslg/issues/15#issuecomment-1796195663
      (when (eq xclip-method 'wl-copy)    ;; 如果 xclip 方法是 wl-copy。
        (set-clipboard-coding-system 'gbk) ;; 设置剪贴板编码系统为 gbk (针对 WSL)。
        (setq interprogram-cut-function
          (lambda (text)
            (start-process "xclip"  nil xclip-program "--trim-newline" "--type" "text/plain;charset=utf-8" text))))))

  ;; `sudo-edit` 包: 以其他用户身份打开文件。
  (unless sys/win32p                   ;; 仅在非 Windows 系统上加载。
    (use-package sudo-edit))

  ;; `so-long` 包: 处理压缩代码。
  (use-package so-long
    :hook (after-init . global-so-long-mode)) ;; 在初始化后启用 `global-so-long-mode`。

  (provide 'init-edit)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;; init-edit.el ends here
