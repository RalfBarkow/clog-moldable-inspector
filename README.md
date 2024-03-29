# clog-moldable-inspector

A [moldable](https://moldabledevelopment.com/) Common Lisp object inspector based on [CLOG](https://github.com/rabbibotton/clog). The inspector is thus shown in a Web browser.

Requires [html-inspector-views](https://codeberg.org/khinsen/html-inspector-views), which defines most of the views used by the inspector.

*Warning:* this package is in an early stage of development. I use it a lot, but it's quite basic for now and many details are likely to change in the future.

Usage:
```
(asdf:load-system :clog-moldable-inspector)
(clog-moldable-inspector:clog-inspect 42)
```

You can replace `42` by any Lisp object of course. That's the point of an inspector.

A good first exploration is inspecting a pathname corresponding to a directory on your computer:
```
(clog-moldable-inspector:clog-inspect
   (merge-pathnames #p"common-lisp/clog-moldable-inspector/"
                    (user-homedir-pathname)))
```

Then click on a filename:

<img src="screenshot-2.png" height="600" />

The inspector acts a bit like a file manager, showing directories and file contents. It does this via specific *views* that are defined on objects of class `pathname`. You can add such views yourself, for your own objects or for any other objects you care about. The basic idea of moldable development is to create context-specific views for your objects as early as possible in the development cycle.

The following screenshot shows where you can click to continue the inspection of an object:

<img src="screenshot-1.png" height="600" />

Finally, a few conviences. You can do
```
(clog-moldable-inspector:clog-inspect)
```
without any argument to inspect the current state of your Common Lisp image, for browsing systems and packages. For browsing systems and packages, there are a few convenient shorthands:
```
(clog-moldable-inspector:clog-inspect-system :clog)
(clog-moldable-inspector:clog-inspect-package :cl)
(clog-moldable-inspector:clog-inspect-class 'clog:clog-element)
```
`clog-inspect-package` with no argument inspects `*package*`.

## License

GPL 3.0

## Acknowledgment

This inspector is heavily influenced by the moldable inspector in [Glamorous Toolkit](https://gtoolkit.com/).
