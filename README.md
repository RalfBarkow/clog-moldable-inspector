# clog-inspector

A [moldable](https://moldabledevelopment.com/) Common Lisp object inspector based on [CLOG](https://github.com/rabbibotton/clog). The inspector is thus shown in a Web browser.

Requires [html-inspector-views](https://codeberg.org/khinsen/html-inspector-views), which defines most of the views used by the inspector.

*Warning:* this package is in an early stage of development. I use it a lot, but it's quite basic for now and many details are likely to change in the future.

Usage:
```
(asdf:load-system :clog-inspector)
(clog-inspector:clog-inspect *package*)
```

You can replace `*package*` by any Lisp object (that's the point of an inspector), but inspecting `*package*` is a good starting point for exploring the inspector. Here is what you see (for [SBCL](http://sbcl.org/)):

<img src="screenshot-1.png" height="600" />

As a second exploration, inspect a pathname corresponding to a directory on your computer:
```
(clog-inspector:clog-inspect
   (merge-pathnames #p"common-lisp/clog-inspector/"
                    (user-homedir-pathname)))
```

Then click on a filename:

<img src="screenshot-2.png" height="600" />

Finally, a few conviences. You can do
```
(clog-inspector:clog-inspect)
```
without any argument to inspect the current state of your Common Lisp image, for browsing systems and packages. For browsing systems and packages, there are convenient shorthands:
```
(clog-inspector:clog-inspect-system :clog)
(clog-inspector:clog-inspect-package :cl)
(clog-inspector:clog-inspect-class 'clog:clog-element)
```
`clog-inspect-package` with no argument inspects `*package*`.

## License

GPL 3.0

## Acknowledgment

This inspector is heavily influenced by the moldable inspector in [Glamorous Toolkit](https://gtoolkit.com/).
