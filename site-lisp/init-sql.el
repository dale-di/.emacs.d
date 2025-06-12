;;; init-sql.el --- Emacs SQL 开发环境配置 -*- lexical-binding: t -*-

;;; Commentary:
;; SQL 开发环境配置，包括语法高亮、自动补全、代码格式化等功能

;;; Code:

;; ejc-sql需要依赖的工具
;; brew install openjdk leiningen
;; 设置环境变量
;; export JAVA_HOME="/opt/homebrew/opt/openjdk/libexec/openjdk.jdk/Contents/Home"
;; export PATH=$JAVA_HOME/bin:$PATH

;; --------------------------------------------------
;; 工具函数
;; --------------------------------------------------
(defun getenv-or (var default)
  "获取环境变量 VAR，不存在则使用 DEFAULT 值。"
  (or (getenv var) default))

(defun my/ejc-export-sql-result-to-utf8-bom-csv (filename)
  "Export current SQL result to UTF-8 BOM CSV file for Excel."
  (interactive "FExport to CSV (UTF-8 with BOM): ")
  (let ((ejc-result-table-impl 'csv)
         (bom "\xEF\xBB\xBF")) ;; UTF-8 BOM
    ;; 记录导出信息到全局变量
    (setq my/csv-export-info (list :filename filename :bom bom :start-time (current-time)))
    ;; 添加 advice 来监听 SQL 执行完成
    (advice-add 'ejc-eval-user-sql-at-point :after #'my/after-sql-execution)
    ;; 执行 SQL 查询
    (ejc-eval-user-sql-at-point)))

(defvar my/csv-export-info nil
  "存储 CSV 导出信息的变量")

;; 备用方案2：手动导出当前缓冲区
(defun my/export-current-buffer-as-csv (filename)
  "Export current buffer as UTF-8 BOM CSV"
  (interactive "FExport to CSV (UTF-8 with BOM): ")
  (let ((bom "\xEF\xBB\xBF")
         (content (buffer-substring-no-properties (point-min) (point-max))))
    (if (string-empty-p (string-trim content))
      (message "Current buffer is empty!")
      (progn
        (with-temp-file filename
          (insert bom)
          (insert content))
        (message "Buffer exported to: %s (with UTF-8 BOM)" filename)))))

(defun my/after-sql-execution (&rest _args)
  "SQL 执行后的 advice 函数"
  (when my/csv-export-info
    ;; 移除 advice 避免重复触发
    (advice-remove 'ejc-eval-user-sql-at-point #'my/after-sql-execution)
    ;; 启动轮询检查
    (run-with-timer 0.2 nil #'my/check-and-export-csv)))

(defun my/check-and-export-csv (&optional attempt)
  "检查并导出 CSV"
  (let* ((attempt (or attempt 0))
            (max-attempts 30)  ;; 最多等待 15 秒
            (info my/csv-export-info)
            (filename (plist-get info :filename))
            (bom (plist-get info :bom))
            (result-buf (get-buffer "*ejc-sql-output*")))

    (cond
        ;; 成功找到结果缓冲区且有内容
        ((and result-buf (buffer-live-p result-buf))
       (with-current-buffer result-buf
         (let ((content (buffer-substring-no-properties (point-min) (point-max))))
           (cond
             ;; 内容为空，继续等待
             ((or (string-empty-p (string-trim content))
                (string-match-p "^[\s\n]*$" content))
               (if (< attempt max-attempts)
                 (run-with-timer 0.5 nil (lambda () (my/check-and-export-csv (1+ attempt))))
                 (progn
                   (setq my/csv-export-info nil)
                   (message "Timeout: No data received after SQL execution"))))

             ;; 仍在执行中
             ((or (string-match-p "Execution\\|Running\\|Processing" content)
                (string-match-p "^\s*Query\\|^\s*SELECT" content))
               (if (< attempt max-attempts)
                 (run-with-timer 0.5 nil (lambda () (my/check-and-export-csv (1+ attempt))))
                 (progn
                   (setq my/csv-export-info nil)
                   (message "Timeout: SQL query execution timeout"))))

             ;; 有有效内容，导出
             (t
               (condition-case err
                 (progn
                   (with-temp-file filename
                     (insert bom)
                     (insert content))
                   (setq my/csv-export-info nil)
                   (message "CSV exported to: %s (with UTF-8 BOM)" filename))
                 (error
                   (setq my/csv-export-info nil)
                   (message "Error exporting CSV: %s" (error-message-string err)))))))))

        ;; 没有找到结果缓冲区，继续等待
        ((< attempt max-attempts)
       (run-with-timer 0.5 nil (lambda () (my/check-and-export-csv (1+ attempt)))))

        ;; 超时
        (t
       (setq my/csv-export-info nil)
       (message "Error: SQL result buffer not found")))))

;; --------------------------------------------------
;; SQL Mode 基础配置
;; --------------------------------------------------
(use-package sql
  :ensure nil  ; 内置包
  :mode ("\\.sql\\'" . sql-mode)
  :config
  (setq sql-electric-stuff 'semicolon))

;; SQL 代码缩进（可选）
;; (use-package sql-indent
;;   :ensure t
;;   :hook (sql-mode . sql-indent-mode))

;; --------------------------------------------------
;; 自动补全配置
;; --------------------------------------------------
(use-package company
  :ensure t
  :diminish
  :config
  (setq company-idle-delay 0.2
    company-minimum-prefix-length 2
    company-tooltip-align-annotations t))

;; --------------------------------------------------
;; EJC-SQL 主配置
;; --------------------------------------------------
(use-package ejc-sql
  :ensure t
  :commands (ejc-sql-mode ejc-create-connection)
  :hook ((sql-mode sql-interactive-mode) . ejc-sql-mode)
  :init
  ;; 基础设置
  (setq nrepl-sync-request-timeout 60
    ejc-use-flx nil
    ejc-completion-enabled t
    ejc-result-table-impl 'orgtbl-mode
    ejc-complete-on-dot t
    ejc-debug nil)  ; 生产环境建议关闭调试

  :config
  ;; 自动补全后端配置
  (with-eval-after-load 'company
    (add-to-list 'company-backends 'ejc-company-backend))
  ;;(define-key ejc-sql-mode-map (kbd "C-c C-e") 'my/ejc-export-sql-result-to-utf8-bom-csv)
  ;; 数据库连接配置示例（取消注释并修改为实际配置）
  ;; MySQL 连接示例
  ;; (ejc-create-connection
  ;;  "local-mysql"
  ;;  :classname "com.mysql.cj.jdbc.Driver"
  ;;  :classpath "~/.m2/repository/mysql/mysql-connector-java/8.0.33/mysql-connector-java-8.0.33.jar"
  ;;  :subprotocol "mysql"
  ;;  :subname "//localhost:3306/database_name"
  ;;  :user (getenv-or "MYSQL_USER" "root")
  ;;  :password (getenv-or "MYSQL_PASSWORD" ""))

  ;; PostgreSQL 连接示例
  ;; (ejc-create-connection
  ;;  "local-postgres"
  ;;  :classname "org.postgresql.Driver"
  ;;  :classpath "~/.m2/repository/org/postgresql/postgresql/42.7.3/postgresql-42.7.3.jar"
  ;;  :subprotocol "postgresql"
  ;;  :subname "//localhost:5432/database_name"
  ;;  :user (getenv-or "PG_USER" "postgres")
  ;;  :password (getenv-or "PG_PASSWORD" ""))

  ;; Oracle 连接示例
  ;; (ejc-create-connection
  ;;  "local-oracle"
  ;;  :classname "oracle.jdbc.OracleDriver"
  ;;  :classpath "~/jdbc/ojdbc11-23.7.0.25.01.jar"
  ;;  :subprotocol "oracle:thin"
  ;;  :subname "@//localhost:1521/ORCL"
  ;;  :user (getenv-or "ORACLE_USER" "system")
  ;;  :password (getenv-or "ORACLE_PASSWORD" "")))
  )
;; --------------------------------------------------
;; SQL 代码格式化
;; --------------------------------------------------
(use-package sqlformat
  :ensure t
  :hook (sql-mode . sqlformat-on-save-mode)
  :custom
  (sqlformat-command 'pgformatter)
  (sqlformat-args '("--keyword-case" "upper"
                     "--function-case" "upper"
                     "--no-space-function")))

;; --------------------------------------------------
;; 弹窗管理
;; --------------------------------------------------
(use-package popwin
  :ensure t
  :config
  (popwin-mode 1)
  (push '("*ejc-sql output*" :noselect t :position bottom :height 0.3)
    popwin:special-display-config)
  (push '("*SQL*" :noselect t :position bottom :height 0.3)
    popwin:special-display-config))

;; --------------------------------------------------
;; Hook 函数定义
;; --------------------------------------------------
(defun my-ejc-sql-mode-setup ()
  "设置 ejc-sql-mode 的环境。"
  (company-mode 1)
  (ejc-eldoc-setup)
  (rainbow-delimiters-mode 1)
  (electric-pair-mode 1)
  ;; 可选的其他模式
  ;; (auto-complete-mode 1)
  ;; (ejc-ac-setup)
  )

(defun my-ejc-sql-connected-setup ()
  "数据库连接后的设置。"
  (ejc-set-fetch-size 100)
  (ejc-set-max-rows 100)
  (ejc-set-show-too-many-rows-message t)
  (ejc-set-column-width-limit 30)
  (ejc-set-use-unicode t))

(defun my-ejc-result-mode-setup ()
  "结果显示模式的设置。"
  (display-line-numbers-mode 1)
  ;; (read-only-mode 1)
  )

;; --------------------------------------------------
;; Hook 注册
;; --------------------------------------------------
(with-eval-after-load 'ejc-sql
  (add-hook 'ejc-sql-minor-mode-hook #'my-ejc-sql-mode-setup)
  (add-hook 'ejc-sql-connected-hook #'my-ejc-sql-connected-setup)
  (add-hook 'ejc-result-mode-hook #'my-ejc-result-mode-setup)

  (define-key ejc-sql-mode-keymap (kbd "C-c C-e") 'my/ejc-export-sql-result-to-utf8-bom-csv)
  ;; 快捷键绑定（可根据需要取消注释）
  ;; (define-key ejc-sql-mode-map (kbd "C-c C-c") #'ejc-eval-user-sql-at-point)
  ;; (define-key ejc-sql-mode-map (kbd "C-c C-b") #'ejc-eval-buffer)
  ;; (define-key ejc-sql-mode-map (kbd "C-c C-r") #'ejc-eval-region)
  ;; (define-key ejc-sql-mode-map (kbd "C-c C-s") #'ejc-show-last-result)
  )

(provide 'init-sql)
;;; init-sql.el ends here
