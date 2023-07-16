
(require 'init-funcs)

(defun sql-setup-backend ()
  "Conditionally setup sql backend."
  (when (eq sql-backend 'lsp)
    (lsp-deferred)))
;; sql mode
(use-package sqlformat 
             :init
(setq sqlformat-command 'sql-formatter)
;; 配置 SQL 缩进样式
(setq sql-indent-offset 4) ; 设置缩进为 4 个空格
(setq sqlformat-args '("-c" "/Users/dale/.sql-formater.json"))

;; 将 sql-indent 绑定到 SQL 模式
;;(add-hook 'sql-mode-hook #'sqlind-minor-mode)
(add-hook 'sql-mode-hook 'sqlformat-on-save-mode))

(use-package sql
    :defer t
    :init
    (progn
      (add-hook 'sql-mode-hook (lambda ()
        (interactive)
        ;;(sql-highlight-sqlite-keywords)
        (sql-setup-backend)
        (save-excursion
      (dolist (keywords sql-mode-postgres-font-lock-keywords)
        (goto-char (point-min))
        (while (re-search-forward (car keywords) nil t)
          (goto-char (+ 1 (match-beginning 0)))
          (when (eql font-lock-keyword-face (face-at-point))
            (backward-char)
            (upcase-word 1)
            (forward-char)))))
        )))
    :config
    (progn
    (add-hook 'sql-interactive-mode-hook
                (lambda () (toggle-truncate-lines t)))
    ;; lsp-sqls
        (setq lsp-sqls-workspace-config-path 'workspace))
    )
(provide 'init-sql)
