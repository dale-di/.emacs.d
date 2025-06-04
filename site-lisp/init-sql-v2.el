;;; init-sql.el --- Emacs SQL 开发环境配置 -*- lexical-binding: t -*-

;; 配置 ejc-sql

;; --------------------------------------------------
;; SQL Mode 和 sql-indent：语法高亮与缩进
;; --------------------------------------------------
(use-package sql
  :ensure t
  :hook ((sql-mode . eglot-ensure)
         (sql-mode . my/sql-setup)))

(defun my/sql-setup ()
  (setq-local company-backends '((company-capf))) ; Eglot 使用 capf 提供补全
  (eglot-ensure))

(setq sql-connection-alist
      '((local-pg
         (sql-product 'postgres)
         (sql-user "dale")
         (sql-password "3N96gcpFfesSDAYHwWCiZTB4TImTJHBH")
         (sql-database "dudujia")
         (sql-server "localhost")
         (sql-port 15432))

        (local-mysql
         (sql-product 'mysql)
         (sql-user "youruser")
         (sql-password "yourpass")
         (sql-database "yourdb")
         (sql-server "127.0.0.1")
         (sql-port 3306))))

(provide 'init-sql)
;;; init-sql.el ends here
