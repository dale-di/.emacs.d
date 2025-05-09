;;; init-buffers.el --- 配置 -*- lexical-binding: t -*-
;;; Commentary:
;;; Code:


;; ---------------------------------
;; 定义两个函数用于切换到下一个或上一个 buffer
;; ---------------------------------
(defgroup my-buffer-utils nil
  "按正则过滤 buffer 的自定义设置."
  :group 'convenience)

(defcustom my/excluded-buffer-name-regexps
  '("^\\*.*\\*$" "^magit.*" "\\.log$")
  "一个正则列表，匹配到的 'buffer-name 将被 `f-normal-buffer` 排除掉."
  :type '(repeat regexp)
  :group 'my-buffer-utils)

(require 'seq)  ;; 确保 seq-some 可用

(defun f-normal-buffer ()
  "过滤“正常” buffer：既非只读、又有文件关联、且名称不匹配 `my/excluded-buffer-name-regexps` 中任意正则。"
  (and
    ;; 不是只读
    (not buffer-read-only)
    ;; 关联了文件
    (buffer-file-name)
    ;; 名称不在排除列表内
    (not
      (seq-some
        (lambda (re)
          (string-match-p re (buffer-name)))   ; 检测名字符串是否匹配正则 :contentReference[oaicite:0]{index=0}
        my/excluded-buffer-name-regexps))))    ; seq-some 返回第一个非 nil 值，否则 nil :conte
(defun c-switch-to-next-buffer ()
  "下一个buffer."
  (interactive)
  (unless (minibufferp)
    (let ((p t) (bn (buffer-name)))
      (switch-to-next-buffer)
      (while (and p (not (f-normal-buffer)))
        (switch-to-next-buffer)
        (when (string= bn (buffer-name)) (setq p nil))))))

(defun c-switch-to-prev-buffer ()
  "上一个buffer."
  (interactive)
  (unless (minibufferp)
    (let ((p t) (bn (buffer-name)))
      (switch-to-prev-buffer)
      (while (and p (not (f-normal-buffer)))
        (switch-to-prev-buffer)
        (when (string= bn (buffer-name)) (setq nil p))))))
(defun comment-region-or-line ()
  "Comments or uncomments the region or the current line if there's no active region."
  (interactive)
  (if (region-active-p)
    (comment-or-uncomment-region (region-beginning) (region-end))
    (comment-or-uncomment-region (line-beginning-position) (line-end-position))))
(global-set-key (kbd "s-M-<left>") 'c-switch-to-prev-buffer)
(global-set-key (kbd "s-M-<right>") 'c-switch-to-next-buffer)

;; 按项目进行切换buffer
(defun my/project-root ()
  "返回当前 buffer 所在项目的根目录路径."
  (when-let ((proj (project-current)))
    (expand-file-name (project-root proj))))

(defun my/buffers-in-current-project ()
  "返回属于当前项目的所有 buffer（包含文件，且通过 `f-normal-buffer` 过滤）."
  (let ((root (my/project-root)))
    (seq-filter
      (lambda (buf)
        (with-current-buffer buf
          (and
            (buffer-file-name)
            (string-prefix-p root (expand-file-name (buffer-file-name))))))
      (buffer-list))))

(defun my/switch-buffer-in-project (direction)
  "在当前项目 buffer 中切换，direction: 为 `next` 或 `prev`."
  (interactive)
  (let* ((buffers (my/buffers-in-current-project))
          (current (current-buffer))
          (len (length buffers))
          (index (cl-position current buffers)))
    (cond
      ((null index)
        (message "当前 buffer 不在项目 buffer 列表中。"))
      ((eq direction 'next)
        (let ((next-index (mod (+ index 1) len)))
           (switch-to-buffer (nth next-index buffers))))
      ((eq direction 'prev)
        (let ((prev-index (mod (- index 1) len)))
           (switch-to-buffer (nth prev-index buffers)))))))


(defun my/next-buffer-in-project ()
  "切换到当前项目中的下一个 buffer."
  (interactive)
  (my/switch-buffer-in-project 'next))

(defun my/prev-buffer-in-project ()
  "切换到当前项目中的上一个 buffer."
  (interactive)
  (my/switch-buffer-in-project 'prev))
(global-set-key (kbd "s-M-[") 'my/prev-buffer-in-project)
(global-set-key (kbd "s-M-]") 'my/next-buffer-in-project)

(provide 'init-buffers)
;;; init-buffers.el ends here
