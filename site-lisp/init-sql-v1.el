;;; init-sql.el --- Emacs SQL 开发环境配置 -*- lexical-binding: t -*-

;; 配置 ejc-sql

;; ejc-sql需要依赖的工具
;; brew install openjdk leiningen
;; 设置环境变量
;; export JAVA_HOME="/opt/homebrew/opt/openjdk/libexec/openjdk.jdk/Contents/Home"
;; export PATH=$JAVA_HOME/bin:$PATH

;; --------------------------------------------------
;; SQL Mode 和 sql-indent：语法高亮与缩进
;; --------------------------------------------------
(require 'sql)  ;; 加载 Emacs 内置 SQL 模式
;;(require 'sql-indent)  ;; 加载 sql-indent，用于智能缩进
;;(add-hook 'sql-mode-hook #'sql-indent-mode)  ;; 进入 SQL 模式时启用缩进

;; 启用 company-mode
;; (use-package company
;;   :ensure t
;;   :config
;;   (global-company-mode)
;;   (setq company-minimum-prefix-length 1)
;;   (setq company-idle-delay 0.2))
(use-package ejc-sql
  :ensure t
  :defer t
  :hook
  ((sql-mode sql-interactive-mode) . ejc-sql-mode)
  :init
  ;; (require 'ejc-company)
  ;; (require 'ejc-autocomplete)
  ;; Load file with actual connections configurations -
  ;; `ejc-create-connection' calls.
  ;; (require 'ejc-databases nil 'noerror)
  (setq ejc-use-flx nil
    ejc-completion-enabled t
    ;; ejc-result-table-impl 'orgtbl-mode
    ejc-result-table-impl 'ejc-result-mode
    nrepl-sync-request-timeout 60
    ejc-debug t)
  :config
  ;; 显示结果为表格
  ;; (setq ejc-result-table-impl 'ejc-result-mode)
  ;; 从环境变量中获取用户名和密码（更安全）
  (defun getenv-or (var default)
    "获取环境变量，不存在则使用默认值。"
    (or (getenv var) default))
  ;; 启用模式和自动补全
  ;; (add-hook 'sql-mode-hook #'ejc-sql-minor-mode)
  ;; (require 'ejc-company)
  (add-hook 'ejc-sql-minor-mode-hook
    (lambda ()
      (company-mode t)
      (auto-complete-mode t)
      (ejc-ac-setup)))
  (with-eval-after-load 'company
    (add-to-list 'company-backends 'ejc-company-backend))
  (setq ejc-complete-on-dot t)  ;; 输入 "." 自动补全


  ;; 定义数据库连接
  ;; (ejc-create-connection
  ;;   "local-mysql"
  ;;   :classname   "com.mysql.cj.jdbc.Driver"
  ;;   :classpath "~/.m2/repository/org/postgresql/postgresql/42.7.3/postgresql-42.7.3.jar"
  ;;   :subprotocol "mysql"
  ;;   :subname "//rm-m5e1j4scvfk7607iz.mysql.rds.aliyuncs.com:3306/xibei_psm_data"
  ;;   :user ""
  ;;   :password "")

  ;; (ejc-create-connection
  ;;   "ddj"
  ;;   :classname   "org.postgresql.Driver"  ; JDBC 驱动类
  ;;   :classpath "~/.m2/repository/org/postgresql/postgresql/42.7.3/postgresql-42.7.3.jar"
  ;;   :subprotocol "postgresql"
  ;;   :subname "//localhost:15432/dudujia"
  ;;   :user "dale"
  ;;   :password (getenv-or "PG_DDJ_PASSWORD" ""))
  ;; (ejc-create-connection
  ;;   "local-oracle"
  ;;   :classname   "oracle.jdbc.OracleDriver"
  ;;   :classpath "~/jdbc/ojdbc11-23.7.0.25.01.jar"
  ;;   :subprotocol "oracle:thin"
  ;;   :subname "@//localhost:1521/ORCL"
  ;;   :user "oracle_user"
  ;; :password "oracle_pass")
  )

  (defun k/ejc-after-emacs-init-hook ()
    (push 'ejc-company-backend company-backends)
    ;; In case of `company-mode' is used by default this can be useful:
    ;; (company-quickhelp-mode)
    )
  (defun k/sql-mode-hook ()
    (ejc-sql-mode t))
  (defun k/ejc-result-mode-hook ()
    (display-line-numbers-mode))
  (defun k/ejc-sql-mode-hook ()
    ;; Enable one of the completion frontend by by default but not both.
    ;; (auto-complete-mode t) ; Enable `auto-complete-mode'
    ;; (ejc-ac-setup)
    (company-mode t)       ; or `company-mode'.
    (ejc-eldoc-setup)      ; Setup ElDoc.
    (font-lock-warn-todo)       ; See custom/look-and-feel.el
    (rainbow-delimiters-mode t) ; https://github.com/Fanael/rainbow-delimiters
    (idle-highlight-mode t)     ; https://github.com/nonsequitur/idle-highlight-mode
    (paredit-everywhere-mode)   ; https://github.com/purcell/paredit-everywhere
    (electric-pair-mode))

  (defun k/ejc-sql-connected-hook ()
    (ejc-set-fetch-size 99)         ; Limit for the number of records to output.
    (ejc-set-max-rows 99)           ; Limit for the number of records in ResultSet.
    (ejc-set-show-too-many-rows-message t) ; Set output 'Too many rows' message.
    (ejc-set-column-width-limit 25) ; Limit for outputing the number of chars per column.
    (ejc-set-use-unicode t)         ; Use unicode symbols for grid borders.
    )


  ;; 快捷键绑定
  (with-eval-after-load 'ejc-sql
    ;; (add-hook 'after-init-hook 'k/ejc-after-emacs-init-hook)
    ;; (add-hook 'sql-mode-hook 'k/sql-mode-hook)
    ;; (add-hook 'ejc-result-mode-hook 'k/ejc-result-mode-hook)
    ;; (add-hook 'ejc-sql-minor-mode-hook 'k/ejc-sql-mode-hook)
    ;; (add-hook 'ejc-sql-connected-hook 'k/ejc-sql-connected-hook)
    ;; (define-key ejc-sql-mode-map (kbd "C-c C-c") #'ejc-eval-user-sql-at-point)
    ;; (define-key ejc-sql-mode-map (kbd "C-c C-b") #'ejc-eval-buffer)
    (define-key sql-mode-map (kbd "C-c C-r") #'sql-send-region)
    (define-key sql-mode-map (kbd "C-c C-b") #'sql-send-buffer)
    (define-key sql-mode-map (kbd "C-c C-z") #'sql-switch-to-buffer)
    )

  (provide 'init-sql)
;;; init-sql.el ends here
