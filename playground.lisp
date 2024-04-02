;;;; Playground view for the CLOG inspector
;;
;;;; Copyright (c) 2024 Konrad Hinsen <konrad.hinsen@fastmail.net>

(in-package :clog-moldable-inspector)

;;
;; Playground view
;;

(hv:defview playground (object t)
  (make-instance 'clog-view
                 :title "Playground"
                 :priority 100
                 :create-fn #'(lambda (parent)
                                (playground-view parent object))))

(defun playground-view (parent object)
  (let* ((view (clog:create-div parent :class "inspector-playground"))
         (ace (clog-ace:create-clog-ace-element view))
         (eval-button (clog:create-button view :content "Eval")))
    (setf (clog-ace:mode ace) "ace/mode/lisp")
    (setf (clog-ace:font-size ace) 14)
    (clog-ace:set-option ace "minLines" "1")
    (clog-ace:set-option ace "maxLines" "Infinity")
    (clog:js-execute ace
                     (format nil "~A.setOption('minLines', 1)"
                             (clog-ace::js-ace ace)))
    (clog:js-execute ace
                     (format nil "~A.setOption('maxLines', Infinity)"
                             (clog-ace::js-ace ace)))
    (clog:set-geometry ace :width (- (clog:client-width parent) 5))
    (setf (clog-ace:text-value ace)
          (-> object playground-package playground-code))
    (clog-ace:resize ace)
    (clog-ace:focus ace)
    (clog:set-on-mouse-click
     eval-button
     #'(lambda (obj event)
         (declare (ignore obj))
         (let* ((current-pane (-> parent
                                  clog:parent-element
                                  clog:parent-element))
                (parent-of-current-pane (-> current-pane clog:parent-element))
                (selection (clog-ace:selected-text ace))
                (text (if (zerop (length selection))
                          (clog-ace:text-value ace)
                          selection)))
           (unless (getf event :shift-key)
             (dolist (pane (following-siblings current-pane))
               (clog:destroy pane)))
           (create-inspector-pane parent-of-current-pane 
                                  (-> text
                                      (eval-in-context object))))))
    (clog:set-on-change
     ace
     #'(lambda (obj)
         (declare (ignore obj))
         (playground-save-code (playground-package object)
                               (clog-ace:text-value ace))))))

;; Suppress the view for GUI classes
(defmethod playground ((object hv:gui-class))
  nil)

;;
;; Eval a string in the context of an object
;;

(defun eval-in-context (string object)
  (let* ((*package* (playground-package object))
         (names (hvs:slot-names object))
         (local-names (mapcar #'(lambda (symbol)
                                  (list (-> symbol symbol-name intern) symbol))
                              names)))
    (eval `(let ((,(intern "*" *package*) ,object))
             (with-slots ,local-names ,object
               ,(with-input-from-string (input string)
                  (read input)))))))

(defun package-for-class (object)
  (-> object class-of class-name symbol-package))

(defun playground-package (object)
  (let* ((base-package (-> object package-for-class))
         (base-package-name (-> base-package package-name))
         (playground-package-name (str:concat base-package-name "/PLAYGROUND")))
    (if-let (playground-package (find-package playground-package-name))
      playground-package
      (make-package playground-package-name
                                   :use (list* base-package-name
                                               "COMMON-LISP"
                                               (package-use-list base-package))))))

;;
;; Persistent storage of playground contents
;;

(defun playground-cache-directory ()
  (-> (merge-pathnames #P".cache/clog-malleable-inspector/"
                       (user-homedir-pathname))
      ensure-directories-exist))

(defun playground-cache-pathname (package)
  (-<> package
       package-name
       (flexi-streams:string-to-octets :external-format :utf-8)
       cl-base32:bytes-to-base32
       (str:concat <> ".lisp")
       (merge-pathnames (playground-cache-directory))))

(defun playground-code (package)
  (let ((pathname (playground-cache-pathname package)))
    (if (probe-file pathname)
        (uiop:read-file-string pathname)
        "")))

(defun playground-save-code (package string)
  (let ((pathname (playground-cache-pathname package)))
    (if (zerop (length string))
        (when (probe-file pathname)
            (delete-file pathname))
        (alexandria:write-string-into-file string pathname
                                           :if-exists :supersede))))
