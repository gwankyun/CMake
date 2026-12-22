source_group
------------

在IDE中定义一个源码分组。有两个不同的签名来创建源码分组。

概要
^^^^^^^^

.. parsed-literal::

  source_group(`\<group\>`_ [FILES <src>...] [REGULAR_EXPRESSION <regex>]
                       [FILE_SETS <fileset>... TARGET <target>]...)

  source_group(`TREE`_ <root> [PREFIX <prefix>] [FILES <src>...])

概述
^^^^^^^^

定义一个组，项目文件中的源文件将被放入该组中。这旨在为Visual Studio设置文件选项卡。

该组的作用域限于调用该命令的目录，并应用于在该目录中创建的目标的源文件。

如果文件集或源文件匹配多个组，则优先选用以 ``FILE_SETS`` 显式列出该文件集、或以 ``FILES``
显式列出该文件的 *最后一个* 组（若存在）。

为确定源文件所属的组，所使用的算法如下：

1. 该文件属于某个文件集：

  .. versionadded:: 4.5

  a. 若存在 :prop_fs:`SOURCE_GROUP` 文件集属性，则使用之。
  b. 搜索显式列出该文件集的 *最后一个* 组。

2. 该文件不属于任何文件集，或没有为该文件集定义过组：

  a. 若存在 :prop_sf:`SOURCE_GROUP` 源文件属性，则使用之。
  b. 搜索显式列出该源文件的 *最后一个* 组。

3. 如果没有任何组显式列出该文件集或该文件，则优先选用正则表达式与该文件匹配的 *最后一个* 组。

``<group>`` 和 ``<prefix>`` 参数可以包含正斜杠或反斜杠来指定子组。反斜杠需要被适当地转义：

.. code-block:: cmake

  source_group(base/subdir ...)
  source_group(outer\\inner ...)
  source_group(TREE <root> PREFIX sources\\inc ...)

.. versionadded:: 3.18
  允许使用正斜杠（\ ``/``\ ）来指定子组。

命令
^^^^^^^^

.. signature::
  source_group(<group> [FILES <src>...] [REGULAR_EXPRESSION <regex>]
                       [FILE_SETS <fileset>... TARGET <target>]...)
  :target: <group>

  选项如下：

  ``<group>``
    组的名称。

  ``FILES <src>...``
    显式指定的任何源文件都将被放入组 ``<group>`` 中。相对路径会被视为相对于当前源目录。

    .. versionadded:: 4.3
      ``FILES`` 的参数可以使用 :manual:`生成器表达式 <cmake-generator-expressions(7)>`。

  ``REGULAR_EXPRESSION <regex>``
    名称与该正则表达式匹配的任何源文件都将被放入组 ``<group>`` 中。

  ``FILE_SETS <fileset>...``
    .. versionadded:: 4.5

    文件集的列表。这些文件集中的文件将被放入组 ``<group>`` 中。 ``FILE_SETS``
    的参数可以使用 :manual:`生成器表达式 <cmake-generator-expressions(7)>`。
    有关 :ref:`文件集 <File Sets>` 的更多细节，请参阅 :manual:`cmake-buildsystem(7)`
    手册。

  ``TARGET <target>``
    .. versionadded:: 4.5

    将先前 ``FILE_SETS`` 关键字声明的文件集与目标 ``<target>`` 相关联。

  .. note::

    模式 ``FILE_SETS <fileset>... TARGET <target>`` 可以重复多次。

.. signature::
  source_group(TREE <root> [PREFIX <prefix>] [FILES <src>...])

  .. versionadded:: 3.8

  选项如下：

  ``TREE <root>``
    CMake 会从 ``<src>`` 文件的路径中自动检测需要创建的源文件组，以使源文件组的结构与项目
    中实际的文件和目录结构保持类似。 ``<src>`` 文件的路径将被截断为相对于 ``<root>`` 的路径。
    如果 ``src`` 中的路径不以 ``root`` 开头，该命令将失败。

  ``PREFIX <prefix>``
    直接位于 ``<root>`` 路径下的源文件组和文件，将被放入 ``<prefix>`` 源文件组中。

  ``FILES <src>...``
    用于创建源文件组结构的文件列表。相对路径会被视为相对于当前源目录。

    .. versionadded:: 4.3
      ``FILES`` 的参数可以使用 :manual:`生成器表达式 <cmake-generator-expressions(7)>`。

遗留支持
^^^^^^^^^^^^^^
为了实现向后兼容，提供了以下简写形式

.. code-block:: cmake

  source_group(<name> <regex>)

相当于

.. code-block:: cmake

  source_group(<name> REGULAR_EXPRESSION <regex>)
