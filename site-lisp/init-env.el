;;; init-env.el --- 配置 -*- lexical-binding: t -*-
;;; Commentary:
;;; Code:


(defconst env-line-regexp
  "^\\(?:\\(?:export\\|exprot\\)[ \t]+\\)?\\([A-Za-z0-9_]+\\)=\\(.*?\\)\\(?:;[ \t]*export[ \t]+\\1;\\)?$"
  "匹配环境变量配置的正则表达式.
支持以下格式：
1. KEY=VALUE
2. KEY=VALUE; export KEY;
3. export KEY=VALUE
4. exprot KEY=VALUE
其中，KEY 只包含字母、数字和下划线，VALUE 为非贪婪匹配的任意字符.")

(defun load-env-file (file-path)
  "加载严格格式的 .env 文件，忽略无效行和注释行.
FILE-PATH 是 .env 文件的路径。有效行格式为 KEY=VALUE 或 export KEY=VALUE."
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
                ;; 特殊处理 PATH
                (if (string= var "PATH")
                  (let ((current-path (getenv "PATH")))
                    (setenv "PATH" (concat value path-separator current-path)))
                  (setenv var value))))
            (t ; 非空无效行
              (message "[WARN] 无效 .env 行: %s" line))))
        (forward-line 1)))))
;; 加载 SSH agent 环境变量
(defun load-ssh-agent-env ()
  "加载当前主机的 SSH agent 环境变量文件."
  (let* ((computer-name (string-trim (shell-command-to-string "scutil --get ComputerName")))
          (ssh-env-file (expand-file-name (format "~/.ssh/environment-%s" computer-name))))
    (when (file-exists-p ssh-env-file)
      (load-env-file ssh-env-file))))(load-ssh-agent-env)
;; -------------------------------
;; 将 shell 环境中的 PATH 变量的值应用到 Emacs 的 exec-path 变量中。
;; -------------------------------
(when (memq window-system '(mac ns x))
  (message "加载 exec-path-from-shell")
  ;; 指定需要加载的环境变量列表
  (setq exec-path-from-shell-variables
    '("PATH" "GOPATH" "GOBIN" "GOPROXY" "JAVA_HOME" "DOUBAO_API_KEY" "DYLD_LIBRARY_PATH"))
  ;; 默认从.zshrc 或 .bashrc 中加载环境变量
  (exec-path-from-shell-initialize))


(use-package envrc
  ;; 当打开文件时执行自定义函数
  :hook (find-file . my/envrc-enable-for-specific-projects)
  :config
  (defun my/envrc-enable-for-specific-projects ()
    "仅在指定目录下启用 envrc，并输出提示信息。"
    ;; 获取当前项目对象（需 Emacs 27+ 支持 `project.el`）
    (let* ((project (project-current))
           ;; 获取项目根路径（展开为绝对路径）
           (project-root (when project (expand-file-name (car (project-roots project)))))
           ;; 允许启用 envrc 的路径前缀列表
           (allowed-prefixes (list
                              (expand-file-name "~/codes/")             ;; 匹配 ~/Work/ 下任意项目
                              (expand-file-name "~/.emacs.d")      ;; 精确匹配 ~/Projects/foo
                              (expand-file-name "~/golang/src/git.xibeidev.com/gfc-cgx/"))))   ;; 精确匹配 ~/Project3/ttt
      ;; 检查当前 project-root 是否属于允许路径
      (if (and project-root
               ;; `seq-some` 判断列表中是否有一个前缀匹配 project-root
               (seq-some (lambda (prefix)
                           (string-prefix-p prefix project-root))
                         allowed-prefixes))
          ;; 如果匹配成功，启用 envrc，并输出提示
          (progn
            (message "✅ 加载 envrc 成功: %s" project-root)
            (envrc-mode +1))
        ;; 如果不匹配，输出未加载提示
        (message "⛔ %s 不允许加载 envrc"
                 (or project-root "未检测到项目目录"))))))

;; (defun load-zprofile ()
;;   "加载当前主机的 zprofile 文件."
;;   (let* ((zprofile-file (expand-file-name "~/.zprofile")))
;;     (when (file-exists-p zprofile-file)
;;       (load-env-file zprofile-file))))(load-zprofile)
(provide 'init-env)
;;; init-env.el ends here
