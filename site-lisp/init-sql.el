;;; init-sql.el --- Emacs SQL 开发环境配置 -*- lexical-binding: t -*-

;; 配置 ejc-sql
;; 启用 company-mode
(use-package company
  :ensure t
  :init (global-company-mode)
  :config
  (setq company-minimum-prefix-length 1)
  (setq company-idle-delay 0.2))
(use-package auto-complete
             :ensure t)
(use-package ejc-sql
  :ensure t
  :defer t
  :init
  (require 'ejc-company)
  (require 'ejc-autocomplete)
;; Load file with actual connections configurations -
;; `ejc-create-connection' calls.
(require 'ejc-databases nil 'noerror)
  :config
  (setq nrepl-sync-request-timeout 60)
  (add-hook 'ejc-sql-mode-hook #'ejc-eldoc-setup)
  (add-hook 'ejc-sql-mode-hook #'company-mode)
  (add-hook 'ejc-sql-mode-hook #'ejc-company-setup)
  (setq clomacs-httpd-default-port 8090) ; Use a port other than 8080.
  (setq ejc-use-flx t)                          ; Enable `flx' fuzzy matching.
  (setq ejc-completion-system 'standard)
  (setq ejc-result-table-impl 'ejc-result-mode) ; Set major-mode for results.
  ;; 设置 JDBC 驱动路径
  (setq ejc-sql-jar-paths '("~/jdbc/mysql-connector-j-9.3.0.jar"
                             "~/jdbc/postgresql-42.7.5.jar"
                             "~/jdbc/ojdbc11-23.7.0.25.01.jar"))

  ;; 定义数据库连接
  (ejc-create-connection
    "local-mysql"
    :classpath "~/jdbc/mysql-connector-j-9.3.0.jar"
    :subprotocol "mysql"
    :subname "//rm-m5e1j4scvfk7607iz.mysql.rds.aliyuncs.com:3306/xibei_psm_data"
    :user ""
    :password "")

  (ejc-create-connection
    "local-pg"
    :classpath "~/jdbc/postgresql-42.7.5.jar"
    :subprotocol "postgresql"
    :subname "//192.168.1.8:5432/wait_for_delicacies"
    :user "dale_wfd"
    :password "")

  (ejc-create-connection
    "local-oracle"
    :classpath "~/jdbc/ojdbc11-23.7.0.25.01.jar"
    :subprotocol "oracle:thin"
    :subname "@//localhost:1521/ORCL"
    :user "oracle_user"
    :password "oracle_pass"))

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
    (add-hook 'after-init-hook 'k/ejc-after-emacs-init-hook)
(add-hook 'sql-mode-hook 'k/sql-mode-hook)
(add-hook 'ejc-result-mode-hook 'k/ejc-result-mode-hook)
(add-hook 'ejc-sql-minor-mode-hook 'k/ejc-sql-mode-hook)
(add-hook 'ejc-sql-connected-hook 'k/ejc-sql-connected-hook)
  (define-key ejc-sql-mode-map (kbd "C-c C-c") #'ejc-eval-user-sql-at-point)
  (define-key ejc-sql-mode-map (kbd "C-c C-b") #'ejc-eval-buffer))

(provide 'init-sql)
;;; init-sql.el ends here
