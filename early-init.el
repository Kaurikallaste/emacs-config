;;; early-init.el --- Pre-GUI startup configuration -*- lexical-binding: t; -*-

;;; Commentary:
;; Loaded before the package system and the first frame are initialised.
;; Anything that affects the initial frame (GUI chrome) belongs here, so it
;; is never drawn and then removed (no flicker, faster startup).

;;; Code:

;; Speed up startup: defer garbage collection, restored in init.el.
(setq gc-cons-threshold most-positive-fixnum
      gc-cons-percentage 0.6)

;; Don't let file-name handlers (tramp, compression) slow down loading init.
(defvar my--file-name-handler-alist file-name-handler-alist)
(setq file-name-handler-alist nil)

;; Prefer newer .el over stale .elc files.
(setq load-prefer-newer t)

;; Native compilation: keep warnings out of the way.
(setq native-comp-async-report-warnings-errors 'silent)

;; Remove GUI elements before the first frame is created.
(push '(menu-bar-lines . 0) default-frame-alist)
(push '(tool-bar-lines . 0) default-frame-alist)
(push '(vertical-scroll-bars) default-frame-alist)
(push '(horizontal-scroll-bars) default-frame-alist)
;; Default size of new frames (including `emacsclient -c'), in columns
;; and rows of the default font.
(push '(width . 200) default-frame-alist)
(push '(height . 70) default-frame-alist)
(setq menu-bar-mode nil
      tool-bar-mode nil
      scroll-bar-mode nil)

;; Don't resize the frame when fonts/UI elements change; avoids redraw cost.
(setq frame-inhibit-implied-resize t)

;; Skip the splash screen and startup noise.
(setq inhibit-startup-screen t
      inhibit-startup-echo-area-message user-login-name
      initial-scratch-message nil)

;;; early-init.el ends here
