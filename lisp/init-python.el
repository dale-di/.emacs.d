;; init-python.el --- Initialize python configurations.	-*- lexical-binding: t -*-

;; Copyright (C) 2010-2025 Vincent Zhang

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
;; Python configurations.
;;

;;; Code:

;; Python Mode
;; Install: pip install pyflakes autopep8
(use-package python
  :ensure nil
  :hook (inferior-python-mode . (lambda ()
                                  (process-query-on-exit-flag
                                    (get-process "Python"))))
  :init
  ;; Disable readline based native completion
  (setq python-shell-completion-native-enable nil)
  :config
  ;; Default to Python 3. Prefer the versioned Python binaries since some
  ;; systems stupidly make the unversioned one point at Python 2.
  (when (and (executable-find "python3")
          (string= python-shell-interpreter "python"))
    (setq python-shell-interpreter "python3"))

  ;; Env vars
  (with-eval-after-load 'exec-path-from-shell
    (exec-path-from-shell-copy-env "PYTHONPATH")))
;; -------------------------------
;; 使用black做格式化
;; -------------------------------
(defun my-python-format-with-black ()
  "使用 Black 格式化当前 Python 缓冲区内容，同时尽量保持光标和窗口显示的位置（采用行偏移恢复）。"
  (interactive)
  (when (and buffer-file-name (executable-find "black"))
    ;; 保存当前光标位置、窗口起始位置以及相对行偏移
    (let* ((orig-point (point))
            (orig-window-start (window-start))
            (line-offset (- (line-number-at-pos orig-point)
                           (line-number-at-pos orig-window-start)))
            (buf (get-buffer-create "*black*"))
            (err-buf (get-buffer-create "*black-errors*"))
            exit-code formatted-code)
      (message "开始格式化: %s %s" orig-point orig-window-start)
      ;; 清空临时 buffer，并调用 black 将输出保存到 buf 中
      (with-current-buffer buf (erase-buffer))
      (setq exit-code
        (call-process-region (point-min) (point-max)
          "black"
          nil                     ;; 不删除输入区域
          (list buf nil err-buf)  ;; stdout 到 buf, stderr 到 err-buf
          nil                     ;; 不显示过程输出
          "-q" "-"))             ;; quiet 模式及读取当前 buffer 内容
      (setq formatted-code (with-current-buffer buf (buffer-string)))
      (if (zerop exit-code)
        (progn
          ;; 替换当前 buffer 内容
          (with-silent-modifications
            (erase-buffer)
            (insert formatted-code))
          ;; 恢复光标和窗口位置
          (goto-char orig-point)
          ;; 从新 buffer 开始向下移动 line-offset 行，并设为窗口起始点
          (save-excursion
            (goto-char (point-min))
            (forward-line line-offset)
            (set-window-start (selected-window) (point) t))
          ;; 刷新语法高亮和重绘
          (if (fboundp 'font-lock-flush)
            (font-lock-flush)
            (with-no-warnings (jit-lock-fontify-buffer)))
          (redisplay t)
          (message "Black 格式化成功"))
        (message "Black 格式化失败，请查看 *black-errors*")))))

(defun my-enable-python-black-formatting ()
  "为 Python 文件在保存前添加 Black 格式化函数。"
  (setq python-indent-offset 4)
  ;;(remove-hook 'before-save-hook #'lsp-format-buffer t)
  ;;(remove-hook 'after-save-hook #'lsp-pyright-format-buffer)
  ;;(remove-hook 'before-save-hook #'delete-trailing-whitespace t)
  ;; 解决报错Disabling backend flymake-proc-legacy-flymake because (error Can’t find a suitable init function)
  (remove-hook 'flymake-diagnostic-functions 'flymake-proc-legacy-flymake)
  (apheleia-mode +1)
  ;;(add-hook 'before-save-hook 'my-python-format-with-black)
  )

;; 仅在 Python mode 下启用
(add-hook 'python-ts-mode-hook 'my-enable-python-black-formatting t)
(add-hook 'python-mode-hook 'my-enable-python-black-formatting t)


(use-package apheleia
  :ensure t
  :init
  (require 'apheleia-formatters)
  :config
  ;; 指定 Black 作为 python-mode 的格式化工具
  ;;(set-formatter! 'black '("black" "-q" "-") :modes '(python-mode))
  (setf (alist-get 'black apheleia-formatters)
    '("black" "-q" "-"))
  (setf (alist-get 'python-mode apheleia-mode-alist)
    '(black))
  (setf (alist-get 'python-ts-mode apheleia-mode-alist)
    '(black))
  (apheleia-global-mode +1))


(provide 'init-python)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;; init-python.el ends here
